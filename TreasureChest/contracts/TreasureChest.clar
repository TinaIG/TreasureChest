;; TreasureChest - Quest-Based Wealth Accumulation Protocol
;; A smart contract for gamified savings through treasure collection and quest completion

;; Constants
(define-constant guild-master tx-sender)
(define-constant err-master-only (err u100))
(define-constant err-chest-not-found (err u101))
(define-constant err-chest-already-exists (err u102))
(define-constant err-insufficient-treasure (err u103))
(define-constant err-invalid-parameter (err u104))
(define-constant err-chest-sealed (err u105))
(define-constant err-unauthorized-access (err u106))

;; Data Variables
(define-data-var total-chests-opened uint u0)
(define-data-var extraction-tax uint u100) ;; 1% = 100 basis points

;; Data Maps
(define-map treasure-chests
  { adventurer: principal }
  {
    chest-title: (string-ascii 50),
    quest-objective: uint,
    treasure-stored: uint,
    loot-increment: uint,
    loot-interval-blocks: uint, ;; blocks between scheduled loot additions
    last-loot-block: uint,
    chest-opened-block: uint,
    chest-accessible: bool,
    auto-compound-enabled: bool
  }
)

(define-map adventurer-records
  { adventurer: principal }
  { 
    total-collected: uint,
    total-extracted: uint,
    bonus-loot: uint
  }
)

(define-map quest-journal
  { adventurer: principal, entry-id: uint }
  {
    entry-value: uint,
    block-timestamp: uint,
    entry-category: (string-ascii 20) ;; "collection", "quest-complete", "bonus"
  }
)

(define-map adventurer-entry-count
  { adventurer: principal }
  { total: uint }
)

;; Read-only functions
(define-read-only (get-chest-info (adventurer principal))
  (map-get? treasure-chests { adventurer: adventurer })
)

(define-read-only (get-adventurer-records (adventurer principal))
  (default-to 
    { total-collected: u0, total-extracted: u0, bonus-loot: u0 }
    (map-get? adventurer-records { adventurer: adventurer })
  )
)

(define-read-only (get-journal-entry (adventurer principal) (entry-id uint))
  (map-get? quest-journal { adventurer: adventurer, entry-id: entry-id })
)

(define-read-only (get-extraction-tax)
  (var-get extraction-tax)
)

(define-read-only (calculate-quest-completion (adventurer principal))
  (let (
    (chest (unwrap! (get-chest-info adventurer) (err err-chest-not-found)))
  )
    (ok {
      completion-rate: (/ (* (get treasure-stored chest) u10000) (get quest-objective chest)),
      treasure-needed: (- (get quest-objective chest) (get treasure-stored chest))
    })
  )
)

(define-read-only (get-journal-entries (adventurer principal))
  (default-to 
    { total: u0 }
    (map-get? adventurer-entry-count { adventurer: adventurer })
  )
)

(define-read-only (get-block-height)
  stacks-block-height
)

;; Public functions
(define-public (open-chest 
  (chest-title (string-ascii 50))
  (quest-objective uint)
  (loot-increment uint)
  (loot-interval-blocks uint)
  (auto-compound-enabled bool)
)
  (let (
    (existing-chest (get-chest-info tx-sender))
    (opening-block stacks-block-height)
  )
    (asserts! (is-none existing-chest) err-chest-already-exists)
    (asserts! (> quest-objective u0) err-invalid-parameter)
    
    (map-set treasure-chests
      { adventurer: tx-sender }
      {
        chest-title: chest-title,
        quest-objective: quest-objective,
        treasure-stored: u0,
        loot-increment: loot-increment,
        loot-interval-blocks: loot-interval-blocks,
        last-loot-block: opening-block,
        chest-opened-block: opening-block,
        chest-accessible: true,
        auto-compound-enabled: auto-compound-enabled
      }
    )
    
    (var-set total-chests-opened (+ (var-get total-chests-opened) u1))
    (ok true)
  )
)

(define-public (collect-loot (collection-amount uint))
  (let (
    (chest (unwrap! (get-chest-info tx-sender) err-chest-not-found))
    (records (get-adventurer-records tx-sender))
    (entry-id (get total (get-journal-entries tx-sender)))
    (current-block stacks-block-height)
  )
    (asserts! (> collection-amount u0) err-invalid-parameter)
    (asserts! (get chest-accessible chest) err-chest-sealed)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? collection-amount tx-sender (as-contract tx-sender)))
    
    ;; Update chest treasure
    (map-set treasure-chests
      { adventurer: tx-sender }
      (merge chest {
        treasure-stored: (+ (get treasure-stored chest) collection-amount),
        last-loot-block: current-block
      })
    )
    
    ;; Update adventurer records
    (map-set adventurer-records
      { adventurer: tx-sender }
      (merge records {
        total-collected: (+ (get total-collected records) collection-amount)
      })
    )
    
    ;; Record journal entry
    (map-set quest-journal
      { adventurer: tx-sender, entry-id: entry-id }
      {
        entry-value: collection-amount,
        block-timestamp: current-block,
        entry-category: "collection"
      }
    )
    
    ;; Increment entry counter
    (map-set adventurer-entry-count
      { adventurer: tx-sender }
      { total: (+ entry-id u1) }
    )
    
    (ok true)
  )
)

(define-public (extract-treasure (extraction-amount uint))
  (let (
    (chest (unwrap! (get-chest-info tx-sender) err-chest-not-found))
    (records (get-adventurer-records tx-sender))
    (tax-deduction (/ (* extraction-amount (var-get extraction-tax)) u10000))
    (net-extraction (- extraction-amount tax-deduction))
  )
    (asserts! (> extraction-amount u0) err-invalid-parameter)
    (asserts! (>= (get treasure-stored chest) extraction-amount) err-insufficient-treasure)
    
    ;; Transfer STX from contract to adventurer (minus tax)
    (try! (as-contract (stx-transfer? net-extraction tx-sender tx-sender)))
    
    ;; Update chest treasure
    (map-set treasure-chests
      { adventurer: tx-sender }
      (merge chest {
        treasure-stored: (- (get treasure-stored chest) extraction-amount)
      })
    )
    
    ;; Update adventurer records
    (map-set adventurer-records
      { adventurer: tx-sender }
      (merge records {
        total-extracted: (+ (get total-extracted records) extraction-amount)
      })
    )
    
    (ok net-extraction)
  )
)

(define-public (update-quest-objective (new-objective uint))
  (let (
    (chest (unwrap! (get-chest-info tx-sender) err-chest-not-found))
  )
    (asserts! (> new-objective u0) err-invalid-parameter)
    
    (map-set treasure-chests
      { adventurer: tx-sender }
      (merge chest { quest-objective: new-objective })
    )
    (ok true)
  )
)

(define-public (toggle-chest-access)
  (let (
    (chest (unwrap! (get-chest-info tx-sender) err-chest-not-found))
  )
    (map-set treasure-chests
      { adventurer: tx-sender }
      (merge chest { chest-accessible: (not (get chest-accessible chest)) })
    )
    (ok (not (get chest-accessible chest)))
  )
)

(define-public (grant-bonus-loot (recipient principal) (bonus-amount uint))
  (let (
    (chest (unwrap! (get-chest-info recipient) err-chest-not-found))
    (records (get-adventurer-records recipient))
    (entry-id (get total (get-journal-entries recipient)))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender guild-master) err-master-only)
    (asserts! (> bonus-amount u0) err-invalid-parameter)
    
    ;; Update chest treasure
    (map-set treasure-chests
      { adventurer: recipient }
      (merge chest {
        treasure-stored: (+ (get treasure-stored chest) bonus-amount)
      })
    )
    
    ;; Update adventurer records with bonus loot
    (map-set adventurer-records
      { adventurer: recipient }
      (merge records {
        bonus-loot: (+ (get bonus-loot records) bonus-amount)
      })
    )
    
    ;; Record as bonus entry
    (map-set quest-journal
      { adventurer: recipient, entry-id: entry-id }
      {
        entry-value: bonus-amount,
        block-timestamp: current-block,
        entry-category: "bonus"
      }
    )
    
    (map-set adventurer-entry-count
      { adventurer: recipient }
      { total: (+ entry-id u1) }
    )
    
    (ok true)
  )
)

;; Admin functions
(define-public (modify-extraction-tax (new-tax uint))
  (begin
    (asserts! (is-eq tx-sender guild-master) err-master-only)
    (asserts! (<= new-tax u1000) err-invalid-parameter) ;; Max 10%
    (var-set extraction-tax new-tax)
    (ok true)
  )
)