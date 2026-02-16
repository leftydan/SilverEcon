;; title: SilverEcon
;; version: 1.0.0
;; summary: Silver economy and elderly care services sector tokenized instrument
;; description: A smart contract that tokenizes elderly care services, allowing investors
;;              to purchase service tokens that represent care credits and enabling
;;              service providers to deliver and track elderly care services on-chain.

;; traits
;;

;; token definitions
;; SIP-010 fungible token for service credits
(define-fungible-token silver-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-not-authorized (err u103))
(define-constant err-service-not-found (err u104))
(define-constant err-service-already-exists (err u105))
(define-constant err-invalid-provider (err u106))
(define-constant err-service-completed (err u107))
(define-constant err-invalid-recipient (err u108))

;; data vars
(define-data-var token-name (string-ascii 32) "SilverEcon Token")
(define-data-var token-symbol (string-ascii 10) "SILVER")
(define-data-var token-decimals uint u6)
(define-data-var total-supply uint u0)
(define-data-var service-id-nonce uint u0)

;; data maps
;; Map to store service provider registrations
(define-map service-providers
  principal
  {
    registered: bool,
    services-completed: uint,
    rating: uint,
    total-tokens-earned: uint
  }
)

;; Map to store service requests
(define-map service-requests
  uint
  {
    requester: principal,
    provider: (optional principal),
    service-type: (string-ascii 64),
    token-amount: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: (optional uint)
  }
)

;; Map to store beneficiary relationships (elderly care recipients)
(define-map beneficiaries
  principal
  {
    sponsor: principal,
    active: bool,
    services-received: uint
  }
)

;; public functions

;; Mint new tokens (owner only)
(define-public (mint (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-mint? silver-token amount recipient))
    (var-set total-supply (+ (var-get total-supply) amount))
    (ok true)
  )
)

;; Transfer tokens between users
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-transfer? silver-token amount sender recipient))
    (match memo to-print (print to-print) 0x)
    (ok true)
  )
)

;; Register as a service provider
(define-public (register-provider)
  (let
    (
      (existing-provider (map-get? service-providers tx-sender))
    )
    (asserts! (is-none existing-provider) err-service-already-exists)
    (map-set service-providers tx-sender {
      registered: true,
      services-completed: u0,
      rating: u50,
      total-tokens-earned: u0
    })
    (ok true)
  )
)

;; Register a beneficiary (elderly care recipient)
(define-public (register-beneficiary (beneficiary-address principal))
  (let
    (
      (existing-beneficiary (map-get? beneficiaries beneficiary-address))
    )
    (asserts! (is-none existing-beneficiary) err-service-already-exists)
    (map-set beneficiaries beneficiary-address {
      sponsor: tx-sender,
      active: true,
      services-received: u0
    })
    (ok true)
  )
)

;; Create a service request
(define-public (create-service-request (service-type (string-ascii 64)) (token-amount uint))
  (let
    (
      (service-id (+ (var-get service-id-nonce) u1))
      (user-balance (ft-get-balance silver-token tx-sender))
    )
    (asserts! (>= user-balance token-amount) err-insufficient-balance)
    (asserts! (> token-amount u0) err-invalid-amount)

    ;; Lock tokens by transferring to contract
    (try! (ft-transfer? silver-token token-amount tx-sender (as-contract tx-sender)))

    (map-set service-requests service-id {
      requester: tx-sender,
      provider: none,
      service-type: service-type,
      token-amount: token-amount,
      status: "pending",
      created-at: stacks-block-height,
      completed-at: none
    })

    (var-set service-id-nonce service-id)
    (ok service-id)
  )
)

;; Accept a service request (provider)
(define-public (accept-service-request (service-id uint))
  (let
    (
      (service (unwrap! (map-get? service-requests service-id) err-service-not-found))
      (provider-info (unwrap! (map-get? service-providers tx-sender) err-invalid-provider))
    )
    (asserts! (get registered provider-info) err-not-authorized)
    (asserts! (is-eq (get status service) "pending") err-service-completed)

    (map-set service-requests service-id (merge service {
      provider: (some tx-sender),
      status: "in-progress"
    }))

    (ok true)
  )
)

;; Complete a service request
(define-public (complete-service-request (service-id uint))
  (let
    (
      (service (unwrap! (map-get? service-requests service-id) err-service-not-found))
      (provider-info (unwrap! (map-get? service-providers tx-sender) err-invalid-provider))
      (token-amount (get token-amount service))
    )
    (asserts! (is-eq (some tx-sender) (get provider service)) err-not-authorized)
    (asserts! (is-eq (get status service) "in-progress") err-service-completed)

    ;; Transfer tokens from contract to provider
    (try! (as-contract (ft-transfer? silver-token token-amount tx-sender (unwrap! (get provider service) err-invalid-provider))))

    ;; Update service request
    (map-set service-requests service-id (merge service {
      status: "completed",
      completed-at: (some stacks-block-height)
    }))

    ;; Update provider stats
    (map-set service-providers tx-sender (merge provider-info {
      services-completed: (+ (get services-completed provider-info) u1),
      total-tokens-earned: (+ (get total-tokens-earned provider-info) token-amount)
    }))

    (ok true)
  )
)

;; Cancel a service request (requester only, if still pending)
(define-public (cancel-service-request (service-id uint))
  (let
    (
      (service (unwrap! (map-get? service-requests service-id) err-service-not-found))
      (token-amount (get token-amount service))
    )
    (asserts! (is-eq tx-sender (get requester service)) err-not-authorized)
    (asserts! (is-eq (get status service) "pending") err-service-completed)

    ;; Refund tokens from contract back to requester
    (try! (as-contract (ft-transfer? silver-token token-amount tx-sender (get requester service))))

    (map-set service-requests service-id (merge service {
      status: "cancelled"
    }))

    (ok true)
  )
)

;; read only functions

;; Get token name
(define-read-only (get-name)
  (ok (var-get token-name))
)

;; Get token symbol
(define-read-only (get-symbol)
  (ok (var-get token-symbol))
)

;; Get token decimals
(define-read-only (get-decimals)
  (ok (var-get token-decimals))
)

;; Get balance of an address
(define-read-only (get-balance (account principal))
  (ok (ft-get-balance silver-token account))
)

;; Get total supply
(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

;; Get token URI
(define-read-only (get-token-uri)
  (ok none)
)

;; Get service provider info
(define-read-only (get-provider-info (provider principal))
  (ok (map-get? service-providers provider))
)

;; Get service request info
(define-read-only (get-service-request (service-id uint))
  (ok (map-get? service-requests service-id))
)

;; Get beneficiary info
(define-read-only (get-beneficiary-info (beneficiary principal))
  (ok (map-get? beneficiaries beneficiary))
)

;; Get current service ID nonce
(define-read-only (get-service-id-nonce)
  (ok (var-get service-id-nonce))
)

;; private functions
;;
