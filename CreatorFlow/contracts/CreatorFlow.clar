;; CreatorFlow - Creator Royalty Management Protocol
;; A smart contract for managing NFT royalties and automatic payment splits

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-percentage (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-split (err u105))
(define-constant err-insufficient-balance (err u106))

;; Data Variables
(define-data-var platform-fee uint u250) ;; 2.5% platform fee (in basis points)

;; Data Maps
;; Store creator profiles
(define-map creators
    principal
    {
        total-earned: uint,
        total-sales: uint,
        active: bool
    }
)

;; Store royalty configurations per NFT collection
(define-map royalty-configs
    principal ;; NFT contract address
    {
        creator: principal,
        royalty-percentage: uint, ;; in basis points (e.g., 1000 = 10%)
        total-volume: uint,
        total-royalties: uint
    }
)

;; Store split configurations for collaborative works
(define-map split-configs
    {nft-contract: principal, split-id: uint}
    {
        recipients: (list 10 principal),
        percentages: (list 10 uint), ;; in basis points
        active: bool
    }
)

;; Counter for split configurations
(define-map split-counters principal uint)

;; Sales history tracking
(define-map sales-history
    {nft-contract: principal, sale-id: uint}
    {
        seller: principal,
        buyer: principal,
        price: uint,
        royalty-paid: uint,
        block-height: uint
    }
)

(define-map sale-counters principal uint)

;; Read-only functions

(define-read-only (get-creator-stats (creator principal))
    (map-get? creators creator)
)

(define-read-only (get-royalty-config (nft-contract principal))
    (map-get? royalty-configs nft-contract)
)

(define-read-only (get-split-config (nft-contract principal) (split-id uint))
    (map-get? split-configs {nft-contract: nft-contract, split-id: split-id})
)

(define-read-only (get-platform-fee)
    (ok (var-get platform-fee))
)

(define-read-only (calculate-royalty (price uint) (royalty-percentage uint))
    (ok (/ (* price royalty-percentage) u10000))
)

(define-read-only (get-sale-history (nft-contract principal) (sale-id uint))
    (map-get? sales-history {nft-contract: nft-contract, sale-id: sale-id})
)

(define-read-only (get-sale-count (nft-contract principal))
    (ok (default-to u0 (map-get? sale-counters nft-contract)))
)

;; Public functions

;; Register a new creator
(define-public (register-creator)
    (let ((existing-creator (map-get? creators tx-sender)))
        (if (is-some existing-creator)
            err-already-exists
            (begin
                (map-set creators tx-sender {
                    total-earned: u0,
                    total-sales: u0,
                    active: true
                })
                (ok true)
            )
        )
    )
)

;; Configure royalties for an NFT collection
(define-public (set-royalty-config (nft-contract principal) (royalty-percentage uint))
    (begin
        (asserts! (> royalty-percentage u0) err-invalid-percentage)
        (asserts! (<= royalty-percentage u5000) err-invalid-percentage) ;; Max 50%
        
        (map-set royalty-configs nft-contract {
            creator: tx-sender,
            royalty-percentage: royalty-percentage,
            total-volume: u0,
            total-royalties: u0
        })
        (ok true)
    )
)

;; Update royalty configuration (only by original creator)
(define-public (update-royalty-percentage (nft-contract principal) (new-percentage uint))
    (let (
        (config (unwrap! (map-get? royalty-configs nft-contract) err-not-found))
    )
        (asserts! (is-eq tx-sender (get creator config)) err-unauthorized)
        (asserts! (> new-percentage u0) err-invalid-percentage)
        (asserts! (<= new-percentage u5000) err-invalid-percentage)
        
        (map-set royalty-configs nft-contract
            (merge config { royalty-percentage: new-percentage })
        )
        (ok true)
    )
)

;; Create a revenue split configuration
(define-public (create-split (nft-contract principal) (recipients (list 10 principal)) (percentages (list 10 uint)))
    (let (
        (split-id (default-to u0 (map-get? split-counters nft-contract)))
        (total-percentage (fold + percentages u0))
    )
        (asserts! (is-eq total-percentage u10000) err-invalid-split) ;; Must total 100%
        (asserts! (is-eq (len recipients) (len percentages)) err-invalid-split)
        (asserts! (> (len recipients) u0) err-invalid-split)
        
        (map-set split-configs 
            {nft-contract: nft-contract, split-id: split-id}
            {
                recipients: recipients,
                percentages: percentages,
                active: true
            }
        )
        (map-set split-counters nft-contract (+ split-id u1))
        (ok split-id)
    )
)

;; Process a sale and distribute royalties
(define-public (process-sale (nft-contract principal) (price uint) (buyer principal))
    (let (
        (royalty-config (unwrap! (map-get? royalty-configs nft-contract) err-not-found))
        (royalty-amount (/ (* price (get royalty-percentage royalty-config)) u10000))
        (platform-fee-amount (/ (* price (var-get platform-fee)) u10000))
        (sale-id (default-to u0 (map-get? sale-counters nft-contract)))
        (current-block-height stacks-block-height)
    )
        ;; Validate price is greater than zero
        (asserts! (> price u0) err-invalid-percentage)
        
        ;; Transfer royalty to creator
        (try! (stx-transfer? royalty-amount tx-sender (get creator royalty-config)))
        
        ;; Transfer platform fee
        (try! (stx-transfer? platform-fee-amount tx-sender contract-owner))
        
        ;; Update royalty config stats
        (map-set royalty-configs nft-contract
            (merge royalty-config {
                total-volume: (+ (get total-volume royalty-config) price),
                total-royalties: (+ (get total-royalties royalty-config) royalty-amount)
            })
        )
        
        ;; Update creator stats
        (match (map-get? creators (get creator royalty-config))
            creator-data (map-set creators (get creator royalty-config)
                (merge creator-data {
                    total-earned: (+ (get total-earned creator-data) royalty-amount),
                    total-sales: (+ (get total-sales creator-data) u1)
                })
            )
            false
        )
        
        ;; Record sale history
        (map-set sales-history
            {nft-contract: nft-contract, sale-id: sale-id}
            {
                seller: tx-sender,
                buyer: buyer,
                price: price,
                royalty-paid: royalty-amount,
                block-height: current-block-height
            }
        )
        (map-set sale-counters nft-contract (+ sale-id u1))
        
        (ok royalty-amount)
    )
)

;; Process a sale with revenue split
(define-public (process-sale-with-split (nft-contract principal) (split-id uint) (price uint) (buyer principal))
    (let (
        (split-config (unwrap! (map-get? split-configs {nft-contract: nft-contract, split-id: split-id}) err-not-found))
        (platform-fee-amount (/ (* price (var-get platform-fee)) u10000))
        (sale-id (default-to u0 (map-get? sale-counters nft-contract)))
        (current-block-height stacks-block-height)
        (recipients (get recipients split-config))
        (percentages (get percentages split-config))
    )
        ;; Validate split is active
        (asserts! (get active split-config) err-unauthorized)
        (asserts! (> price u0) err-invalid-percentage)
        
        ;; Transfer platform fee
        (try! (stx-transfer? platform-fee-amount tx-sender contract-owner))
        
        ;; Distribute to split recipients
        (try! (distribute-split-payments tx-sender recipients percentages price))
        
        ;; Record sale history
        (map-set sales-history
            {nft-contract: nft-contract, sale-id: sale-id}
            {
                seller: tx-sender,
                buyer: buyer,
                price: price,
                royalty-paid: (- price platform-fee-amount),
                block-height: current-block-height
            }
        )
        (map-set sale-counters nft-contract (+ sale-id u1))
        
        (ok true)
    )
)

;; Helper function to distribute split payments
(define-private (distribute-split-payments (sender principal) (recipients (list 10 principal)) (percentages (list 10 uint)) (total-amount uint))
    (let (
        (payment-data (map make-payment-tuple recipients percentages))
    )
        (fold process-payment payment-data (ok sender))
    )
)

;; Helper to create payment tuple
(define-private (make-payment-tuple (recipient principal) (percentage uint))
    { recipient: recipient, percentage: percentage }
)

;; Helper to process individual payment
(define-private (process-payment (payment-info { recipient: principal, percentage: uint }) (sender-response (response principal uint)))
    (match sender-response
        sender (let (
            (amount (/ (* u1000000 (get percentage payment-info)) u10000))
        )
            (match (stx-transfer? amount sender (get recipient payment-info))
                success (ok sender)
                error (err error)
            )
        )
        error (err error)
    )
)

;; Admin function to update platform fee
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-percentage) ;; Max 10%
        (var-set platform-fee new-fee)
        (ok true)
    )
)

;; Deactivate a split configuration
(define-public (deactivate-split (nft-contract principal) (split-id uint))
    (let (
        (split-config (unwrap! (map-get? split-configs {nft-contract: nft-contract, split-id: split-id}) err-not-found))
    )
        (map-set split-configs
            {nft-contract: nft-contract, split-id: split-id}
            (merge split-config { active: false })
        )
        (ok true)
    )
)

;; Initialize contract
(begin
    (map-set creators contract-owner {
        total-earned: u0,
        total-sales: u0,
        active: true
    })
)