;; DiviNet Dividend Tracker Smart Contract
;; Automatically distributes company profits as dividends to shareholders

;; ===== CONSTANTS =====

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-ALREADY-INITIALIZED (err u103))
(define-constant ERR-NOT-INITIALIZED (err u104))
(define-constant ERR-SHAREHOLDER-EXISTS (err u105))
(define-constant ERR-SHAREHOLDER-NOT-FOUND (err u106))
(define-constant ERR-INVALID-SHARES (err u107))
(define-constant ERR-NO-DIVIDENDS (err u108))
(define-constant ERR-ALREADY-CLAIMED (err u109))
(define-constant ERR-DISTRIBUTION-FAILED (err u110))
(define-constant MAX-SHARES u10000) ;; 100.00% with 2 decimals

;; ===== DATA STORAGE =====

;; Company information
(define-data-var company-name (string-ascii 50) "")
(define-data-var company-admin principal CONTRACT-OWNER)
(define-data-var is-initialized bool false)
(define-data-var total-shares uint u0)
(define-data-var dividend-pool uint u0)
(define-data-var dividend-per-share uint u0)
(define-data-var current-distribution-id uint u0)

;; Shareholder data
(define-map shareholders
    principal
    {
        shares: uint,
        last-claimed-distribution: uint,
        total-dividends-received: uint,
        is-active: bool
    }
)

;; Distribution history
(define-map distribution-history
    uint ;; distribution-id
    {
        total-amount: uint,
        dividend-per-share: uint,
        timestamp: uint,
        shareholders-count: uint
    }
)

;; Dividend claims tracking
(define-map dividend-claims
    {shareholder: principal, distribution-id: uint}
    {claimed: bool, amount: uint}
)

;; Active shareholders list (for enumeration)
(define-data-var active-shareholders-count uint u0)

;; ===== PRIVATE FUNCTIONS =====

(define-private (is-contract-owner)
    (is-eq tx-sender (var-get company-admin))
)

(define-private (is-initialized-check)
    (var-get is-initialized)
)

(define-private (calculate-dividend-amount (shares uint) (per-share-amount uint))
    (/ (* shares per-share-amount) u10000)
)

(define-private (update-shareholder-claim (shareholder principal) (distribution-id uint) (amount uint))
    (begin
        (map-set dividend-claims
            {shareholder: shareholder, distribution-id: distribution-id}
            {claimed: true, amount: amount}
        )
        (match (map-get? shareholders shareholder)
            existing-data
            (map-set shareholders shareholder
                (merge existing-data {
                    last-claimed-distribution: distribution-id,
                    total-dividends-received: (+ (get total-dividends-received existing-data) amount)
                })
            )
            false
        )
    )
)

(define-private (validate-shares-total (new-shares uint))
    (let ((current-total (var-get total-shares)))
        (<= (+ current-total new-shares) MAX-SHARES)
    )
)

;; ===== PUBLIC FUNCTIONS =====

;; Initialize the dividend system
(define-public (initialize-company (name (string-ascii 50)) (admin principal))
    (begin
        (asserts! (not (var-get is-initialized)) ERR-ALREADY-INITIALIZED)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        (var-set company-name name)
        (var-set company-admin admin)
        (var-set is-initialized true)
        (ok true)
    )
)

;; Add a new shareholder
(define-public (add-shareholder (shareholder principal) (shares uint))
    (begin
        (asserts! (is-initialized-check) ERR-NOT-INITIALIZED)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        (asserts! (> shares u0) ERR-INVALID-SHARES)
        (asserts! (is-none (map-get? shareholders shareholder)) ERR-SHAREHOLDER-EXISTS)
        (asserts! (validate-shares-total shares) ERR-INVALID-SHARES)
        
        (map-set shareholders shareholder {
            shares: shares,
            last-claimed-distribution: u0,
            total-dividends-received: u0,
            is-active: true
        })
        (var-set total-shares (+ (var-get total-shares) shares))
        (var-set active-shareholders-count (+ (var-get active-shareholders-count) u1))
        (ok true)
    )
)

;; Update shareholder shares
(define-public (update-shares (shareholder principal) (new-shares uint))
    (begin
        (asserts! (is-initialized-check) ERR-NOT-INITIALIZED)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        (asserts! (> new-shares u0) ERR-INVALID-SHARES)
        
        (match (map-get? shareholders shareholder)
            existing-data
            (let ((old-shares (get shares existing-data))
                  (shares-diff (if (>= new-shares old-shares)
                                 (- new-shares old-shares)
                                 (- old-shares new-shares))))
                (if (>= new-shares old-shares)
                    (asserts! (validate-shares-total shares-diff) ERR-INVALID-SHARES)
                    true
                )
                (map-set shareholders shareholder
                    (merge existing-data {shares: new-shares})
                )
                (var-set total-shares
                    (if (>= new-shares old-shares)
                        (+ (var-get total-shares) shares-diff)
                        (- (var-get total-shares) shares-diff)
                    )
                )
                (ok true)
            )
            ERR-SHAREHOLDER-NOT-FOUND
        )
    )
)

;; Deposit company profits for dividend distribution
(define-public (deposit-profits (amount uint))
    (begin
        (asserts! (is-initialized-check) ERR-NOT-INITIALIZED)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> (var-get total-shares) u0) ERR-INVALID-SHARES)
        
        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update dividend pool and calculate per-share amount
        (var-set dividend-pool (+ (var-get dividend-pool) amount))
        (let ((new-distribution-id (+ (var-get current-distribution-id) u1))
              (per-share-amount (/ (* amount u10000) (var-get total-shares))))
            
            (var-set dividend-per-share per-share-amount)
            (var-set current-distribution-id new-distribution-id)
            
            ;; Record distribution history
            (map-set distribution-history new-distribution-id {
                total-amount: amount,
                dividend-per-share: per-share-amount,
                timestamp: stacks-block-height,
                shareholders-count: (var-get active-shareholders-count)
            })
            
            (ok new-distribution-id)
        )
    )
)

;; Claim dividend for a shareholder
(define-public (claim-dividend (distribution-id uint))
    (begin
        (asserts! (is-initialized-check) ERR-NOT-INITIALIZED)
        (asserts! (<= distribution-id (var-get current-distribution-id)) ERR-NO-DIVIDENDS)
        
        (match (map-get? shareholders tx-sender)
            shareholder-data
            (begin
                (asserts! (get is-active shareholder-data) ERR-SHAREHOLDER-NOT-FOUND)
                
                ;; Check if already claimed
                (match (map-get? dividend-claims {shareholder: tx-sender, distribution-id: distribution-id})
                    claim-data
                    (asserts! (not (get claimed claim-data)) ERR-ALREADY-CLAIMED)
                    true ;; Not claimed yet, continue
                )
                
                ;; Get distribution info
                (match (map-get? distribution-history distribution-id)
                    distribution-data
                    (let ((dividend-amount (calculate-dividend-amount 
                                           (get shares shareholder-data) 
                                           (get dividend-per-share distribution-data))))
                        (asserts! (> dividend-amount u0) ERR-NO-DIVIDENDS)
                        (asserts! (>= (var-get dividend-pool) dividend-amount) ERR-INSUFFICIENT-BALANCE)
                        
                        ;; Transfer dividend to shareholder
                        (try! (as-contract (stx-transfer? dividend-amount tx-sender tx-sender)))
                        
                        ;; Update tracking
                        (update-shareholder-claim tx-sender distribution-id dividend-amount)
                        (var-set dividend-pool (- (var-get dividend-pool) dividend-amount))
                        
                        (ok dividend-amount)
                    )
                    ERR-NO-DIVIDENDS
                )
            )
            ERR-SHAREHOLDER-NOT-FOUND
        )
    )
)

;; Remove shareholder (only admin)
(define-public (remove-shareholder (shareholder principal))
    (begin
        (asserts! (is-initialized-check) ERR-NOT-INITIALIZED)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
        
        (match (map-get? shareholders shareholder)
            existing-data
            (begin
                (map-set shareholders shareholder
                    (merge existing-data {is-active: false})
                )
                (var-set total-shares (- (var-get total-shares) (get shares existing-data)))
                (var-set active-shareholders-count (- (var-get active-shareholders-count) u1))
                (ok true)
            )
            ERR-SHAREHOLDER-NOT-FOUND
        )
    )
)

;; ===== READ-ONLY FUNCTIONS =====

;; Get company information
(define-read-only (get-company-info)
    {
        name: (var-get company-name),
        admin: (var-get company-admin),
        initialized: (var-get is-initialized),
        total-shares: (var-get total-shares),
        dividend-pool: (var-get dividend-pool),
        current-distribution-id: (var-get current-distribution-id),
        active-shareholders: (var-get active-shareholders-count)
    }
)

;; Get shareholder information
(define-read-only (get-shareholding (shareholder principal))
    (map-get? shareholders shareholder)
)

;; Get dividend balance for shareholder for specific distribution
(define-read-only (get-dividend-balance (shareholder principal) (distribution-id uint))
    (match (map-get? shareholders shareholder)
        shareholder-data
        (match (map-get? distribution-history distribution-id)
            distribution-data
            (let ((dividend-amount (calculate-dividend-amount 
                                   (get shares shareholder-data) 
                                   (get dividend-per-share distribution-data))))
                (match (map-get? dividend-claims {shareholder: shareholder, distribution-id: distribution-id})
                    claim-data
                    (if (get claimed claim-data) u0 dividend-amount)
                    dividend-amount
                )
            )
            u0
        )
        u0
    )
)

;; Get total shares in the system
(define-read-only (get-total-shares)
    (var-get total-shares)
)

;; Get current dividend pool
(define-read-only (get-dividend-pool)
    (var-get dividend-pool)
)

;; Get distribution history
(define-read-only (get-distribution-info (distribution-id uint))
    (map-get? distribution-history distribution-id)
)

;; Check if dividend has been claimed
(define-read-only (has-claimed-dividend (shareholder principal) (distribution-id uint))
    (match (map-get? dividend-claims {shareholder: shareholder, distribution-id: distribution-id})
        claim-data (get claimed claim-data)
        false
    )
)

;; Get current dividend per share
(define-read-only (get-dividend-per-share)
    (var-get dividend-per-share)
)
