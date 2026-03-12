;; title: copyright-registry
;; version: 1.0.0
;; summary: Blockchain-powered digital copyright registry for creative works
;; description: Register and timestamp creative works with immutable proof of ownership

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-category (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-empty-title (err u106))
(define-constant err-empty-hash (err u107))
(define-constant err-same-owner (err u108))
(define-constant err-revoked-work (err u109))
(define-constant err-invalid-work-id (err u110))

;; Registration status constants
(define-constant status-active "active")
(define-constant status-revoked "revoked")
(define-constant status-disputed "disputed")
(define-constant status-transferred "transferred")

;; Category constants
(define-constant category-literature "literature")
(define-constant category-visual-arts "visual-arts")
(define-constant category-music "music")
(define-constant category-film "film")
(define-constant category-software "software")
(define-constant category-other "other")

;; Data Variables
(define-data-var registration-counter uint u0)
(define-data-var total-registrations uint u0)
(define-data-var total-transfers uint u0)
(define-data-var contract-active bool true)

;; Data Maps
;; Main registration storage
(define-map registrations
  uint
  {
    title: (string-ascii 256),
    description: (string-utf8 1024),
    content-hash: (buff 32),
    category: (string-ascii 32),
    owner: principal,
    registrant: principal,
    block-height: uint,
    timestamp: uint,
    status: (string-ascii 32),
    last-updated: uint
  }
)

;; Content hash to work ID mapping (prevents duplicate registrations)
(define-map content-hash-registry
  (buff 32)
  uint
)

;; Owner to work IDs mapping
(define-map owner-works
  principal
  (list 100 uint)
)

;; Transfer history tracking
(define-map transfer-history
  uint
  (list 50 {
    from: principal,
    to: principal,
    block-height: uint,
    timestamp: uint
  })
)

;; Category statistics
(define-map category-count
  (string-ascii 32)
  uint
)

;; Work metadata and additional information
(define-map work-metadata
  uint
  {
    file-type: (optional (string-ascii 32)),
    file-size: (optional uint),
    external-url: (optional (string-ascii 256)),
    license-type: (optional (string-ascii 64)),
    additional-notes: (optional (string-utf8 512))
  }
)

;; Dispute records
(define-map dispute-records
  uint
  {
    disputed-by: principal,
    dispute-reason: (string-utf8 512),
    dispute-timestamp: uint,
    resolved: bool
  }
)

;; Private Functions

;; Validate category
(define-private (is-valid-category (category (string-ascii 32)))
  (or
    (is-eq category category-literature)
    (is-eq category category-visual-arts)
    (is-eq category category-music)
    (is-eq category category-film)
    (is-eq category category-software)
    (is-eq category category-other)
  )
)

;; Validate status
(define-private (is-valid-status (status (string-ascii 32)))
  (or
    (is-eq status status-active)
    (is-eq status status-revoked)
    (is-eq status status-disputed)
    (is-eq status status-transferred)
  )
)

;; Increment category counter
(define-private (increment-category-count (category (string-ascii 32)))
  (let
    (
      (current-count (default-to u0 (map-get? category-count category)))
    )
    (map-set category-count category (+ current-count u1))
  )
)

;; Add work to owner's list
(define-private (add-work-to-owner (owner principal) (work-id uint))
  (let
    (
      (current-works (default-to (list) (map-get? owner-works owner)))
    )
    (map-set owner-works owner (unwrap-panic (as-max-len? (append current-works work-id) u100)))
  )
)

;; Record transfer in history
(define-private (record-transfer (work-id uint) (from principal) (to principal) (height uint))
  (let
    (
      (current-history (default-to (list) (map-get? transfer-history work-id)))
      (new-transfer {
        from: from,
        to: to,
        block-height: height,
        timestamp: height
      })
    )
    (map-set transfer-history work-id 
      (unwrap-panic (as-max-len? (append current-history new-transfer) u50))
    )
  )
)

;; Public Functions

;; Register a new creative work
(define-public (register-work 
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (content-hash (buff 32))
    (category (string-ascii 32))
  )
  (let
    (
      (new-work-id (+ (var-get registration-counter) u1))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (var-get contract-active) (err u999))
    (asserts! (> (len title) u0) err-empty-title)
    (asserts! (> (len content-hash) u0) err-empty-hash)
    (asserts! (is-valid-category category) err-invalid-category)
    (asserts! (is-none (map-get? content-hash-registry content-hash)) err-already-registered)
    
    ;; Store registration
    (map-set registrations new-work-id {
      title: title,
      description: description,
      content-hash: content-hash,
      category: category,
      owner: caller,
      registrant: caller,
      block-height: current-height,
      timestamp: current-height,
      status: status-active,
      last-updated: current-height
    })
    
    ;; Map content hash to work ID
    (map-set content-hash-registry content-hash new-work-id)
    
    ;; Update counters and owner registry
    (var-set registration-counter new-work-id)
    (var-set total-registrations (+ (var-get total-registrations) u1))
    (increment-category-count category)
    (add-work-to-owner caller new-work-id)
    
    (ok new-work-id)
  )
)

;; Add metadata to registered work
(define-public (add-work-metadata
    (work-id uint)
    (file-type (optional (string-ascii 32)))
    (file-size (optional uint))
    (external-url (optional (string-ascii 256)))
    (license-type (optional (string-ascii 64)))
    (additional-notes (optional (string-utf8 512)))
  )
  (let
    (
      (work (unwrap! (map-get? registrations work-id) err-not-found))
      (caller tx-sender)
    )
    ;; Only owner can add metadata
    (asserts! (is-eq caller (get owner work)) err-unauthorized)
    
    (map-set work-metadata work-id {
      file-type: file-type,
      file-size: file-size,
      external-url: external-url,
      license-type: license-type,
      additional-notes: additional-notes
    })
    
    (ok true)
  )
)

;; Transfer ownership of a registered work
(define-public (transfer-ownership (work-id uint) (new-owner principal))
  (let
    (
      (work (unwrap! (map-get? registrations work-id) err-not-found))
      (current-owner (get owner work))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    ;; Validate transfer
    (asserts! (is-eq caller current-owner) err-unauthorized)
    (asserts! (not (is-eq current-owner new-owner)) err-same-owner)
    (asserts! (is-eq (get status work) status-active) err-revoked-work)
    
    ;; Update ownership
    (map-set registrations work-id (merge work {
      owner: new-owner,
      status: status-transferred,
      last-updated: current-height
    }))
    
    ;; Record transfer
    (record-transfer work-id current-owner new-owner current-height)
    (add-work-to-owner new-owner work-id)
    (var-set total-transfers (+ (var-get total-transfers) u1))
    
    (ok true)
  )
)

;; Update registration status
(define-public (update-status (work-id uint) (new-status (string-ascii 32)))
  (let
    (
      (work (unwrap! (map-get? registrations work-id) err-not-found))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    ;; Only owner can update status
    (asserts! (is-eq caller (get owner work)) err-unauthorized)
    (asserts! (is-valid-status new-status) err-invalid-status)
    
    (map-set registrations work-id (merge work {
      status: new-status,
      last-updated: current-height
    }))
    
    (ok true)
  )
)

;; Revoke a registration
(define-public (revoke-registration (work-id uint))
  (let
    (
      (work (unwrap! (map-get? registrations work-id) err-not-found))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    ;; Only owner can revoke
    (asserts! (is-eq caller (get owner work)) err-unauthorized)
    
    (map-set registrations work-id (merge work {
      status: status-revoked,
      last-updated: current-height
    }))
    
    (ok true)
  )
)

;; File a dispute against a registration
(define-public (file-dispute 
    (work-id uint)
    (reason (string-utf8 512))
  )
  (let
    (
      (work (unwrap! (map-get? registrations work-id) err-not-found))
      (caller tx-sender)
      (current-height stacks-block-height)
    )
    ;; Cannot dispute own work
    (asserts! (not (is-eq caller (get owner work))) err-unauthorized)
    
    ;; Record dispute
    (map-set dispute-records work-id {
      disputed-by: caller,
      dispute-reason: reason,
      dispute-timestamp: current-height,
      resolved: false
    })
    
    ;; Update work status
    (map-set registrations work-id (merge work {
      status: status-disputed,
      last-updated: current-height
    }))
    
    (ok true)
  )
)

;; Resolve a dispute (contract owner only)
(define-public (resolve-dispute (work-id uint) (resolution-status (string-ascii 32)))
  (let
    (
      (dispute (unwrap! (map-get? dispute-records work-id) err-not-found))
      (work (unwrap! (map-get? registrations work-id) err-not-found))
      (current-height stacks-block-height)
    )
    ;; Only contract owner can resolve disputes
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-status resolution-status) err-invalid-status)
    
    ;; Mark dispute as resolved
    (map-set dispute-records work-id (merge dispute {
      resolved: true
    }))
    
    ;; Update work status
    (map-set registrations work-id (merge work {
      status: resolution-status,
      last-updated: current-height
    }))
    
    (ok true)
  )
)

;; Update contract active status (contract owner only)
(define-public (set-contract-status (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active active)
    (ok true)
  )
)

;; Read-Only Functions

;; Get registration details
(define-read-only (get-registration (work-id uint))
  (ok (map-get? registrations work-id))
)

;; Get work metadata
(define-read-only (get-work-metadata (work-id uint))
  (ok (map-get? work-metadata work-id))
)

;; Get work ID by content hash
(define-read-only (get-work-by-hash (content-hash (buff 32)))
  (ok (map-get? content-hash-registry content-hash))
)

;; Get works owned by a principal
(define-read-only (get-owner-works (owner principal))
  (ok (map-get? owner-works owner))
)

;; Get transfer history for a work
(define-read-only (get-transfer-history (work-id uint))
  (ok (map-get? transfer-history work-id))
)

;; Get dispute record
(define-read-only (get-dispute (work-id uint))
  (ok (map-get? dispute-records work-id))
)

;; Get category count
(define-read-only (get-category-count (category (string-ascii 32)))
  (ok (default-to u0 (map-get? category-count category)))
)

;; Get total registrations
(define-read-only (get-total-registrations)
  (ok (var-get total-registrations))
)

;; Get total transfers
(define-read-only (get-total-transfers)
  (ok (var-get total-transfers))
)

;; Get current registration counter
(define-read-only (get-registration-counter)
  (ok (var-get registration-counter))
)

;; Check if content hash is already registered
(define-read-only (is-hash-registered (content-hash (buff 32)))
  (ok (is-some (map-get? content-hash-registry content-hash)))
)

;; Verify ownership of a work
(define-read-only (verify-ownership (work-id uint) (claimed-owner principal))
  (match (map-get? registrations work-id)
    work (ok (is-eq (get owner work) claimed-owner))
    (ok false)
  )
)

;; Get contract status
(define-read-only (is-contract-active)
  (ok (var-get contract-active))
)

;; Get work status
(define-read-only (get-work-status (work-id uint))
  (match (map-get? registrations work-id)
    work (ok (some (get status work)))
    (ok none)
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

