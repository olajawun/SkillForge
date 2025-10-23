;; SkillForge - Decentralized Freelance Skills Marketplace
;; Connect talent with opportunities in a trustless environment

;; Constants
(define-constant platform-owner tx-sender)
(define-constant err-gig-not-found (err u401))
(define-constant err-unauthorized (err u402))
(define-constant err-already-claimed (err u403))
(define-constant err-low-balance (err u404))
(define-constant err-invalid-input (err u405))
(define-constant err-expired (err u406))

;; Data variables
(define-data-var gig-counter uint u0)
(define-data-var service-charge uint u150) ;; 1.5%

;; Gig listings
(define-map skill-gigs
  uint
  {
    client: principal,
    description: (string-ascii 100),
    reward: uint,
    expiry: uint,
    state: (string-ascii 10), ;; "open", "taken", "closed"
    freelancer: (optional principal)
  }
)

;; Freelancer records
(define-map talent-profiles
  principal
  {
    gigs-done: uint,
    reputation: uint,
    earnings: uint
  }
)

;; Read-only functions
(define-read-only (fetch-gig (gig-id uint))
  (map-get? skill-gigs gig-id)
)

(define-read-only (fetch-talent (freelancer principal))
  (map-get? talent-profiles freelancer)
)

(define-read-only (total-gigs)
  (var-get gig-counter)
)

(define-read-only (compute-fee (amount uint))
  (/ (* amount (var-get service-charge)) u10000)
)

;; Private functions
(define-private (boost-talent (freelancer principal) (reward uint))
  (let ((profile (default-to {gigs-done: u0, reputation: u50, earnings: u0} (map-get? talent-profiles freelancer))))
    (map-set talent-profiles freelancer {
      gigs-done: (+ (get gigs-done profile) u1),
      reputation: (+ (get reputation profile) u15),
      earnings: (+ (get earnings profile) reward)
    })
  )
)

;; Public functions

;; Post a new gig
(define-public (post-gig 
  (description (string-ascii 100))
  (reward-amount uint)
  (duration uint))
  (let ((gig-id (+ (var-get gig-counter) u1))
        (expiry (+ block-height duration)))
    
    (asserts! (and (>= (len description) u1) (<= (len description) u100)) err-invalid-input)
    (asserts! (> reward-amount u0) err-invalid-input)
    (asserts! (> duration u0) err-invalid-input)
    (asserts! (>= (stx-get-balance tx-sender) reward-amount) err-low-balance)
    
    (try! (stx-transfer? reward-amount tx-sender (as-contract tx-sender)))
    
    (map-set skill-gigs gig-id {
      client: tx-sender,
      description: description,
      reward: reward-amount,
      expiry: expiry,
      state: "open",
      freelancer: none
    })
    
    (var-set gig-counter gig-id)
    (ok gig-id)
  )
)

;; Claim gig
(define-public (claim-gig (gig-id uint))
  (let ((gig (unwrap! (map-get? skill-gigs gig-id) err-gig-not-found)))
    (asserts! (is-eq (get state gig) "open") err-already-claimed)
    (asserts! (<= block-height (get expiry gig)) err-expired)
    (asserts! (not (is-eq tx-sender (get client gig))) err-unauthorized)
    
    (let ((reward (get reward gig))
          (fee (compute-fee reward))
          (payout (- reward fee)))
      
      (map-set skill-gigs gig-id (merge gig {
        state: "taken",
        freelancer: (some tx-sender)
      }))
      
      (try! (as-contract (stx-transfer? payout tx-sender tx-sender)))
      (boost-talent tx-sender payout)
      
      (ok payout)
    )
  )
)

;; Cancel gig
(define-public (cancel-gig (gig-id uint))
  (let ((gig (unwrap! (map-get? skill-gigs gig-id) err-gig-not-found)))
    (asserts! (is-eq tx-sender (get client gig)) err-unauthorized)
    (asserts! (is-eq (get state gig) "open") err-already-claimed)
    
    (map-set skill-gigs gig-id (merge gig {state: "closed"}))
    (try! (as-contract (stx-transfer? (get reward gig) tx-sender (get client gig))))
    
    (ok gig-id)
  )
)

;; Extend deadline
(define-public (extend-deadline (gig-id uint) (extra-time uint))
  (let ((gig (unwrap! (map-get? skill-gigs gig-id) err-gig-not-found)))
    (asserts! (is-eq tx-sender (get client gig)) err-unauthorized)
    (asserts! (is-eq (get state gig) "open") err-already-claimed)
    
    (map-set skill-gigs gig-id (merge gig {
      expiry: (+ (get expiry gig) extra-time)
    }))
    
    (ok (+ (get expiry gig) extra-time))
  )
)

;; Tip freelancer
(define-public (tip-talent (freelancer principal) (amount uint))
  (begin
    (asserts! (not (is-eq (as-contract tx-sender) freelancer)) err-invalid-input)
    (asserts! (> amount u0) err-invalid-input)
    (asserts! (>= (stx-get-balance tx-sender) amount) err-low-balance)
    (asserts! (not (is-eq tx-sender freelancer)) err-unauthorized)
    
    (try! (stx-transfer? amount tx-sender freelancer))
    
    (let ((profile (default-to {gigs-done: u0, reputation: u50, earnings: u0} (map-get? talent-profiles freelancer))))
      (map-set talent-profiles freelancer (merge profile {
        reputation: (+ (get reputation profile) u8),
        earnings: (+ (get earnings profile) amount)
      }))
    )
    
    (ok amount)
  )
)

;; Admin functions
(define-public (adjust-service-charge (new-charge uint))
  (begin
    (asserts! (is-eq tx-sender platform-owner) err-unauthorized)
    (asserts! (<= new-charge u800) err-invalid-input)
    (var-set service-charge new-charge)
    (ok new-charge)
  )
)

(print "SkillForge initialized - Your skills, your terms!")