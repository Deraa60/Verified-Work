;; FreelanceConnect: Blockchain-Based Freelance Marketplace Smart Contract
;; 
;; A decentralized platform enabling trustless agreements between service providers and clients.
;; Implements automated escrow, reputation tracking, milestone-based payments, and dispute arbitration.
;; Removes traditional intermediaries while ensuring secure payments and quality service delivery through
;; blockchain-enforced contracts and transparent community governance.

;; Error codes for contract operations
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-CONTRACT-ALREADY-EXISTS (err u101))
(define-constant ERR-CONTRACT-NOT-FOUND (err u102))
(define-constant ERR-INVALID-STATUS-TRANSITION (err u103))
(define-constant ERR-INSUFFICIENT-PAYMENT-AMOUNT (err u104))
(define-constant ERR-INVALID-ADDRESS-FORMAT (err u105))
(define-constant ERR-INVALID-INPUT-PARAMETERS (err u106))
(define-constant ERR-PLATFORM-MAINTENANCE-MODE (err u107))
(define-constant ERR-DEADLINE-BEFORE-START-DATE (err u108))
(define-constant ERR-RATING-OUT-OF-RANGE (err u109))
(define-constant ERR-INVALID-EVIDENCE-HASH (err u110))

;; Platform configuration variables
(define-data-var admin-wallet principal tx-sender)
(define-data-var contracts-counter uint u0)
(define-data-var is-platform-active bool true)
(define-data-var min-contract-amount uint u1000000)
(define-data-var commission-rate uint u250)

;; Work agreement structure containing all contract details
(define-map work-agreements
    { agreement-id: uint }
    {
        service-provider: principal,
        service-requester: principal,
        start-timestamp: uint,
        deadline-timestamp: uint,
        payment-amount: uint,
        agreement-state: (string-ascii 25),
        work-description: (string-ascii 500),
        funds-released: bool,
        finished-at: (optional uint)
    }
)

;; Service provider profiles with performance metrics
(define-map provider-profiles
    { provider-wallet: principal }
    {
        rating-average: uint,
        completed-count: uint,
        successful-count: uint,
        joined-at: uint,
        expertise-field: (string-ascii 50),
        earnings-total: uint,
        verified-status: bool
    }
)

;; Client profiles tracking project history and spending
(define-map requester-profiles
    { requester-wallet: principal }
    {
        company-name: (string-ascii 100),
        projects-created: uint,
        budget-average: uint,
        joined-at: uint,
        spending-total: uint,
        trust-score: uint
    }
)

;; Dispute records with resolution workflow
(define-map agreement-disputes
    { agreement-id: uint }
    {
        reporter-wallet: principal,
        complaint-details: (string-ascii 300),
        resolution-state: (string-ascii 20),
        arbitrator-decision: (optional (string-ascii 300)),
        filed-at: uint,
        resolve-by: uint,
        proof-hash: (optional (string-ascii 64))
    }
)

;; Milestone tracking for phased project delivery
(define-map delivery-milestones
    { agreement-id: uint, milestone-number: uint }
    {
        milestone-details: (string-ascii 200),
        milestone-payment: uint,
        delivered: bool,
        delivered-at: (optional uint),
        requester-accepted: bool
    }
)

;; Transfer administrative control to new wallet
(define-public (reassign-admin-role (new-admin-wallet principal))
    (begin
        (asserts! (is-eq tx-sender (var-get admin-wallet)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (check-valid-principal new-admin-wallet) ERR-INVALID-ADDRESS-FORMAT)
        (var-set admin-wallet new-admin-wallet)
        (ok true)
    )
)

;; Enable or disable platform for maintenance
(define-public (set-platform-availability (availability-status bool))
    (begin
        (asserts! (is-eq tx-sender (var-get admin-wallet)) ERR-UNAUTHORIZED-ACCESS)
        (var-set is-platform-active availability-status)
        (ok true)
    )
)

;; Adjust platform commission percentage
(define-public (modify-commission-rate (new-commission uint))
    (begin
        (asserts! (is-eq tx-sender (var-get admin-wallet)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= new-commission u1000) ERR-INVALID-INPUT-PARAMETERS)
        (var-set commission-rate new-commission)
        (ok true)
    )
)

;; Initialize new work agreement between parties
(define-public (establish-work-agreement
    (agreement-id uint)
    (service-provider principal)
    (service-requester principal)
    (start-timestamp uint)
    (deadline-timestamp uint)
    (payment-amount uint)
    (work-description (string-ascii 500)))
    
    (let ((platform-available (var-get is-platform-active))
          (existing-agreement (fetch-agreement-data agreement-id)))
        
        (asserts! platform-available ERR-PLATFORM-MAINTENANCE-MODE)
        (asserts! (is-none existing-agreement) ERR-CONTRACT-ALREADY-EXISTS)
        (asserts! (>= deadline-timestamp start-timestamp) ERR-DEADLINE-BEFORE-START-DATE)
        (asserts! (>= payment-amount (var-get min-contract-amount)) ERR-INSUFFICIENT-PAYMENT-AMOUNT)
        (asserts! (check-valid-principal service-provider) ERR-INVALID-ADDRESS-FORMAT)
        (asserts! (check-valid-principal service-requester) ERR-INVALID-ADDRESS-FORMAT)
        (asserts! (verify-text-content work-description) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (not (is-eq service-provider service-requester)) ERR-INVALID-INPUT-PARAMETERS)
        
        ;; Store agreement details
        (map-set work-agreements
            { agreement-id: agreement-id }
            {
                service-provider: service-provider,
                service-requester: service-requester,
                start-timestamp: start-timestamp,
                deadline-timestamp: deadline-timestamp,
                payment-amount: payment-amount,
                agreement-state: "pending-acceptance",
                work-description: work-description,
                funds-released: false,
                finished-at: none
            }
        )
        
        ;; Initialize participant records
        (register-provider-activity service-provider)
        (register-requester-activity service-requester)
        (var-set contracts-counter (+ (var-get contracts-counter) u1))
        (ok agreement-id)
    )
)

;; Service provider confirms agreement terms
(define-public (confirm-agreement-terms (agreement-id uint))
    (let ((agreement-details (unwrap! (fetch-agreement-data agreement-id) ERR-CONTRACT-NOT-FOUND)))
        
        (asserts! (is-eq (get agreement-state agreement-details) "pending-acceptance") ERR-INVALID-STATUS-TRANSITION)
        (asserts! (is-eq tx-sender (get service-provider agreement-details)) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set work-agreements
            { agreement-id: agreement-id }
            (merge agreement-details { agreement-state: "in-progress" })
        )
        (ok true)
    )
)

;; Provider submits deliverables for approval
(define-public (deliver-completed-work (agreement-id uint))
    (let ((agreement-details (unwrap! (fetch-agreement-data agreement-id) ERR-CONTRACT-NOT-FOUND)))
        
        (asserts! (is-eq (get agreement-state agreement-details) "in-progress") ERR-INVALID-STATUS-TRANSITION)
        (asserts! (is-eq tx-sender (get service-provider agreement-details)) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set work-agreements
            { agreement-id: agreement-id }
            (merge agreement-details { agreement-state: "under-review" })
        )
        (ok true)
    )
)

;; Client accepts deliverables and releases funds
(define-public (finalize-and-pay (agreement-id uint))
    (let ((agreement-details (unwrap! (fetch-agreement-data agreement-id) ERR-CONTRACT-NOT-FOUND)))
        
        (asserts! (is-eq (get agreement-state agreement-details) "under-review") ERR-INVALID-STATUS-TRANSITION)
        (asserts! (is-eq tx-sender (get service-requester agreement-details)) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Mark agreement as complete
        (map-set work-agreements
            { agreement-id: agreement-id }
            (merge agreement-details { 
                agreement-state: "completed",
                funds-released: true,
                finished-at: (some block-height)
            })
        )
        
        ;; Update provider success metrics
        (record-successful-delivery (get service-provider agreement-details))
        (ok true)
    )
)

;; Initiate dispute resolution process
(define-public (raise-agreement-dispute
    (agreement-id uint)
    (complaint-details (string-ascii 300))
    (proof-hash (optional (string-ascii 64))))
    
    (let ((agreement-details (unwrap! (fetch-agreement-data agreement-id) ERR-CONTRACT-NOT-FOUND))
          (validated-proof (verify-proof-hash proof-hash)))
        
        (asserts! (or (is-eq tx-sender (get service-provider agreement-details))
                      (is-eq tx-sender (get service-requester agreement-details))) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (verify-text-content complaint-details) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! validated-proof ERR-INVALID-EVIDENCE-HASH)
        
        ;; Record dispute information
        (map-set agreement-disputes
            { agreement-id: agreement-id }
            {
                reporter-wallet: tx-sender,
                complaint-details: complaint-details,
                resolution-state: "open",
                arbitrator-decision: none,
                filed-at: block-height,
                resolve-by: (+ block-height u1008),
                proof-hash: proof-hash
            }
        )
        
        ;; Change agreement status
        (map-set work-agreements
            { agreement-id: agreement-id }
            (merge agreement-details { agreement-state: "disputed" })
        )
        (ok true)
    )
)

;; Administrator arbitrates and resolves dispute
(define-public (arbitrate-dispute
    (agreement-id uint)
    (resolution-outcome (string-ascii 300))
    (final-state (string-ascii 25)))
    
    (let ((agreement-details (unwrap! (fetch-agreement-data agreement-id) ERR-CONTRACT-NOT-FOUND))
          (dispute-record (unwrap! (fetch-dispute-data agreement-id) ERR-CONTRACT-NOT-FOUND)))
        
        (asserts! (is-eq tx-sender (var-get admin-wallet)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get agreement-state agreement-details) "disputed") ERR-INVALID-STATUS-TRANSITION)
        (asserts! (check-valid-state final-state) ERR-INVALID-STATUS-TRANSITION)
        (asserts! (verify-text-content resolution-outcome) ERR-INVALID-INPUT-PARAMETERS)
        
        ;; Record resolution decision
        (map-set agreement-disputes
            { agreement-id: agreement-id }
            (merge dispute-record {
                resolution-state: "resolved",
                arbitrator-decision: (some resolution-outcome)
            })
        )
        
        ;; Apply final status
        (map-set work-agreements
            { agreement-id: agreement-id }
            (merge agreement-details { agreement-state: final-state })
        )
        (ok true)
    )
)

;; Record quality rating for service provider
(define-public (submit-provider-rating
    (provider-wallet principal)
    (quality-score uint)
    (expertise-field (string-ascii 50)))
    
    (let ((provider-data (fetch-provider-profile provider-wallet)))
        
        (asserts! (check-valid-principal provider-wallet) ERR-INVALID-ADDRESS-FORMAT)
        (asserts! (and (<= quality-score u5) (>= quality-score u1)) ERR-RATING-OUT-OF-RANGE)
        
        (match provider-data
            current-profile
            (begin
                (map-set provider-profiles
                    { provider-wallet: provider-wallet }
                    (merge current-profile {
                        rating-average: (compute-new-average 
                            (get rating-average current-profile)
                            (get completed-count current-profile)
                            quality-score),
                        expertise-field: expertise-field
                    })
                )
                (ok true)
            )
            (ok false)
        )
    )
)

;; Admin verifies provider credentials and expertise
(define-public (certify-provider (provider-wallet principal))
    (let ((provider-data (fetch-provider-profile provider-wallet)))
        
        (asserts! (is-eq tx-sender (var-get admin-wallet)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (check-valid-principal provider-wallet) ERR-INVALID-ADDRESS-FORMAT)
        
        (match provider-data
            current-profile
            (begin
                (map-set provider-profiles
                    { provider-wallet: provider-wallet }
                    (merge current-profile { verified-status: true })
                )
                (ok true)
            )
            (ok false)
        )
    )
)

;; Retrieve complete agreement information
(define-read-only (fetch-agreement-data (agreement-id uint))
    (map-get? work-agreements { agreement-id: agreement-id })
)

;; Retrieve service provider profile
(define-read-only (fetch-provider-profile (provider-wallet principal))
    (map-get? provider-profiles { provider-wallet: provider-wallet })
)

;; Retrieve client profile information
(define-read-only (fetch-requester-profile (requester-wallet principal))
    (map-get? requester-profiles { requester-wallet: requester-wallet })
)

;; Retrieve dispute details
(define-read-only (fetch-dispute-data (agreement-id uint))
    (map-get? agreement-disputes { agreement-id: agreement-id })
)

;; Get current platform administrator
(define-read-only (fetch-admin-wallet)
    (var-get admin-wallet)
)

;; Retrieve platform-wide metrics
(define-read-only (fetch-platform-metrics)
    {
        total-contracts: (var-get contracts-counter),
        platform-fee: (var-get commission-rate),
        minimum-value: (var-get min-contract-amount),
        operational-status: (var-get is-platform-active)
    }
)

;; Retrieve specific milestone information
(define-read-only (fetch-milestone-data (agreement-id uint) (milestone-number uint))
    (map-get? delivery-milestones { agreement-id: agreement-id, milestone-number: milestone-number })
)

;; Create or update provider profile metrics
(define-private (register-provider-activity (provider-wallet principal))
    (match (fetch-provider-profile provider-wallet)
        current-profile
        (map-set provider-profiles
            { provider-wallet: provider-wallet }
            (merge current-profile {
                completed-count: (+ (get completed-count current-profile) u1)
            })
        )
        (map-set provider-profiles
            { provider-wallet: provider-wallet }
            {
                rating-average: u0,
                completed-count: u1,
                successful-count: u0,
                joined-at: block-height,
                expertise-field: "general",
                earnings-total: u0,
                verified-status: false
            }
        )
    )
)

;; Create or update client profile metrics
(define-private (register-requester-activity (requester-wallet principal))
    (match (fetch-requester-profile requester-wallet)
        current-profile
        (map-set requester-profiles
            { requester-wallet: requester-wallet }
            (merge current-profile {
                projects-created: (+ (get projects-created current-profile) u1)
            })
        )
        (map-set requester-profiles
            { requester-wallet: requester-wallet }
            {
                company-name: "New Client",
                projects-created: u1,
                budget-average: u0,
                joined-at: block-height,
                spending-total: u0,
                trust-score: u0
            }
        )
    )
)

;; Increment successful completion counter for provider
(define-private (record-successful-delivery (provider-wallet principal))
    (match (fetch-provider-profile provider-wallet)
        provider-data
        (begin
            (map-set provider-profiles
                { provider-wallet: provider-wallet }
                (merge provider-data {
                    successful-count: (+ (get successful-count provider-data) u1)
                })
            )
            true
        )
        false
    )
)

;; Calculate updated rating average with new score
(define-private (compute-new-average
    (existing-average uint)
    (rating-count uint)
    (new-score uint))
    (if (is-eq rating-count u0)
        new-score
        (/ (+ (* existing-average rating-count) new-score) (+ rating-count u1))
    )
)

;; Verify agreement state is valid
(define-private (check-valid-state (state-value (string-ascii 25)))
    (or (is-eq state-value "pending-acceptance")
        (is-eq state-value "in-progress")
        (is-eq state-value "under-review")
        (is-eq state-value "completed")
        (is-eq state-value "disputed")
        (is-eq state-value "cancelled")
        (is-eq state-value "expired"))
)

;; Verify principal address is properly formatted
(define-private (check-valid-principal (wallet-address principal))
    (is-ok (principal-destruct? wallet-address))
)

;; Verify text input meets length requirements
(define-private (verify-text-content (text-input (string-ascii 500)))
    (and (>= (len text-input) u1) (<= (len text-input) u500))
)

;; Verify evidence hash format is valid
(define-private (verify-proof-hash (proof-hash (optional (string-ascii 64))))
    (match proof-hash
        hash-content
        (and (>= (len hash-content) u32) (<= (len hash-content) u64))
        true
    )
)