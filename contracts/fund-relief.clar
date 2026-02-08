;; FundRelief - Blockchain Aid Crowdfunding DAO
;; A decentralized platform for verified humanitarian crowdfunding campaigns
;; with milestone-based fund releases and community governance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-campaign-not-active (err u104))
(define-constant err-already-verified (err u105))
(define-constant err-campaign-ended (err u106))
(define-constant err-goal-not-met (err u107))
(define-constant err-already-voted (err u108))
(define-constant err-milestone-not-found (err u109))
(define-constant err-insufficient-funds (err u110))
(define-constant err-voting-ended (err u111))
(define-constant err-milestone-not-approved (err u112))
(define-constant err-already-withdrawn (err u113))
(define-constant err-campaign-paused (err u114))
(define-constant err-no-refund-available (err u115))
(define-constant err-already-claimed (err u116))

;; Campaign status constants
(define-constant status-pending u0)
(define-constant status-active u1)
(define-constant status-completed u2)
(define-constant status-cancelled u3)
(define-constant status-paused u4)

;; Minimum and maximum values
(define-constant min-goal u1000000) ;; 1 STX minimum
(define-constant voting-period u144) ;; ~1 day in blocks
(define-constant max-milestones u10)

;; Data Variables
(define-data-var campaign-nonce uint u0)
(define-data-var milestone-nonce uint u0)
(define-data-var platform-fee-percentage uint u2) ;; 2% platform fee

;; Data Maps

;; Campaign storage with comprehensive metadata
(define-map campaigns
  { campaign-id: uint }
  {
    organizer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    goal-amount: uint,
    raised-amount: uint,
    withdrawn-amount: uint,
    start-block: uint,
    end-block: uint,
    status: uint,
    verified: bool,
    milestone-count: uint,
    completed-milestones: uint
  }
)

;; Donation tracking per campaign per donor
(define-map donations
  { campaign-id: uint, donor: principal }
  { amount: uint, refunded: bool }
)

;; Milestone definitions and tracking
(define-map milestones
  { campaign-id: uint, milestone-id: uint }
  {
    description: (string-ascii 200),
    funding-percentage: uint,
    proof-submitted: bool,
    proof-description: (string-ascii 300),
    approved: bool,
    vote-end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    withdrawn: bool
  }
)

;; Vote tracking to prevent double voting
(define-map votes
  { campaign-id: uint, milestone-id: uint, voter: principal }
  { vote: bool }
)

;; Admin privileges
(define-map admins
  { admin: principal }
  { active: bool }
)

;; Campaign donor list for refund processing
(define-map campaign-donors
  { campaign-id: uint, donor-index: uint }
  { donor: principal }
)

(define-map donor-count
  { campaign-id: uint }
  { count: uint }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if caller is admin or owner
(define-private (is-admin-or-owner)
  (or 
    (is-contract-owner)
    (default-to false (get active (map-get? admins { admin: tx-sender })))
  )
)

;; Calculate platform fee
(define-private (calculate-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

;; Add donor to campaign donor list
(define-private (add-donor-to-list (campaign-id uint) (donor principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? donor-count { campaign-id: campaign-id }))))
    )
    (map-set campaign-donors
      { campaign-id: campaign-id, donor-index: current-count }
      { donor: donor }
    )
    (map-set donor-count
      { campaign-id: campaign-id }
      { count: (+ current-count u1) }
    )
    (ok true)
  )
)

;; Public Functions

;; Initialize contract owner as admin
(map-set admins { admin: contract-owner } { active: true })

;; Add new admin (owner only)
(define-public (add-admin (new-admin principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set admins { admin: new-admin } { active: true }))
  )
)

;; Remove admin (owner only)
(define-public (remove-admin (admin principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set admins { admin: admin } { active: false }))
  )
)

;; Create new campaign
(define-public (create-campaign 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (goal-amount uint)
    (duration-blocks uint)
  )
  (let
    (
      (campaign-id (var-get campaign-nonce))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height duration-blocks))
    )
    (asserts! (>= goal-amount min-goal) err-invalid-amount)
    (map-set campaigns
      { campaign-id: campaign-id }
      {
        organizer: tx-sender,
        title: title,
        description: description,
        goal-amount: goal-amount,
        raised-amount: u0,
        withdrawn-amount: u0,
        start-block: start-block,
        end-block: end-block,
        status: status-pending,
        verified: false,
        milestone-count: u0,
        completed-milestones: u0
      }
    )
    (var-set campaign-nonce (+ campaign-id u1))
    (ok campaign-id)
  )
)

;; Add milestone to campaign (organizer only, before verification)
(define-public (add-milestone
    (campaign-id uint)
    (description (string-ascii 200))
    (funding-percentage uint)
  )
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (milestone-id (get milestone-count campaign))
    )
    (asserts! (is-eq tx-sender (get organizer campaign)) err-unauthorized)
    (asserts! (not (get verified campaign)) err-already-verified)
    (asserts! (< milestone-id max-milestones) err-invalid-amount)
    (asserts! (<= funding-percentage u100) err-invalid-amount)
    (map-set milestones
      { campaign-id: campaign-id, milestone-id: milestone-id }
      {
        description: description,
        funding-percentage: funding-percentage,
        proof-submitted: false,
        proof-description: "",
        approved: false,
        vote-end-block: u0,
        yes-votes: u0,
        no-votes: u0,
        withdrawn: false
      }
    )
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { milestone-count: (+ milestone-id u1) })
    )
    (ok milestone-id)
  )
)

;; Verify and activate campaign (admin only)
(define-public (verify-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-admin-or-owner) err-unauthorized)
    (asserts! (is-eq (get status campaign) status-pending) err-campaign-not-active)
    (asserts! (> (get milestone-count campaign) u0) err-invalid-amount)
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { verified: true, status: status-active })
    )
    (ok true)
  )
)

;; Donate to active campaign
(define-public (donate-to-campaign (campaign-id uint) (amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (existing-donation (default-to { amount: u0, refunded: false } 
        (map-get? donations { campaign-id: campaign-id, donor: tx-sender })))
    )
    (asserts! (is-eq (get status campaign) status-active) err-campaign-not-active)
    (asserts! (< stacks-block-height (get end-block campaign)) err-campaign-ended)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update donation record
    (if (is-eq (get amount existing-donation) u0)
      (unwrap! (add-donor-to-list campaign-id tx-sender) err-invalid-amount)
      true
    )
    
    (map-set donations
      { campaign-id: campaign-id, donor: tx-sender }
      { 
        amount: (+ (get amount existing-donation) amount),
        refunded: false
      }
    )
    
    ;; Update campaign raised amount
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { raised-amount: (+ (get raised-amount campaign) amount) })
    )
    (ok true)
  )
)

;; Submit proof for milestone completion (organizer only)
(define-public (submit-milestone-proof
    (campaign-id uint)
    (milestone-id uint)
    (proof-description (string-ascii 300))
  )
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (milestone (unwrap! (map-get? milestones { campaign-id: campaign-id, milestone-id: milestone-id }) 
        err-milestone-not-found))
    )
    (asserts! (is-eq tx-sender (get organizer campaign)) err-unauthorized)
    (asserts! (is-eq (get status campaign) status-active) err-campaign-not-active)
    (map-set milestones
      { campaign-id: campaign-id, milestone-id: milestone-id }
      (merge milestone {
        proof-submitted: true,
        proof-description: proof-description,
        vote-end-block: (+ stacks-block-height voting-period)
      })
    )
    (ok true)
  )
)

;; Vote on milestone approval (community governance)
(define-public (vote-on-milestone
    (campaign-id uint)
    (milestone-id uint)
    (approve bool)
  )
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (milestone (unwrap! (map-get? milestones { campaign-id: campaign-id, milestone-id: milestone-id }) 
        err-milestone-not-found))
      (donation (unwrap! (map-get? donations { campaign-id: campaign-id, donor: tx-sender }) 
        err-unauthorized))
      (existing-vote (map-get? votes { campaign-id: campaign-id, milestone-id: milestone-id, voter: tx-sender }))
    )
    (asserts! (get proof-submitted milestone) err-milestone-not-found)
    (asserts! (< stacks-block-height (get vote-end-block milestone)) err-voting-ended)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (> (get amount donation) u0) err-unauthorized)
    
    ;; Record vote
    (map-set votes
      { campaign-id: campaign-id, milestone-id: milestone-id, voter: tx-sender }
      { vote: approve }
    )
    
    ;; Update vote counts (weighted by donation amount)
    (map-set milestones
      { campaign-id: campaign-id, milestone-id: milestone-id }
      (merge milestone {
        yes-votes: (if approve (+ (get yes-votes milestone) (get amount donation)) (get yes-votes milestone)),
        no-votes: (if approve (get no-votes milestone) (+ (get no-votes milestone) (get amount donation)))
      })
    )
    (ok true)
  )
)

;; Finalize milestone voting and approve if passed
(define-public (finalize-milestone-vote
    (campaign-id uint)
    (milestone-id uint)
  )
  (let
    (
      (milestone (unwrap! (map-get? milestones { campaign-id: campaign-id, milestone-id: milestone-id }) 
        err-milestone-not-found))
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (>= stacks-block-height (get vote-end-block milestone)) err-voting-ended)
    (asserts! (get proof-submitted milestone) err-milestone-not-found)
    
    ;; Approve if yes votes exceed no votes
    (let
      (
        (approved (> (get yes-votes milestone) (get no-votes milestone)))
      )
      (map-set milestones
        { campaign-id: campaign-id, milestone-id: milestone-id }
        (merge milestone { approved: approved })
      )
      
      ;; Update completed milestones count if approved
      (if approved
        (map-set campaigns
          { campaign-id: campaign-id }
          (merge campaign { completed-milestones: (+ (get completed-milestones campaign) u1) })
        )
        true
      )
      (ok approved)
    )
  )
)

;; Withdraw funds for approved milestone (organizer only)
(define-public (withdraw-milestone-funds
    (campaign-id uint)
    (milestone-id uint)
  )
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (milestone (unwrap! (map-get? milestones { campaign-id: campaign-id, milestone-id: milestone-id }) 
        err-milestone-not-found))
    )
    (asserts! (is-eq tx-sender (get organizer campaign)) err-unauthorized)
    (asserts! (get approved milestone) err-milestone-not-approved)
    (asserts! (not (get withdrawn milestone)) err-already-withdrawn)
    (asserts! (not (is-eq (get status campaign) status-paused)) err-campaign-paused)
    
    (let
      (
        (withdrawal-amount (/ (* (get raised-amount campaign) (get funding-percentage milestone)) u100))
        (fee (calculate-fee withdrawal-amount))
        (net-amount (- withdrawal-amount fee))
      )
      (asserts! (<= (+ (get withdrawn-amount campaign) withdrawal-amount) (get raised-amount campaign)) 
        err-insufficient-funds)
      
      ;; Transfer funds to organizer
      (try! (as-contract (stx-transfer? net-amount tx-sender (get organizer campaign))))
      
      ;; Transfer fee to contract owner
      (try! (as-contract (stx-transfer? fee tx-sender contract-owner)))
      
      ;; Update records
      (map-set milestones
        { campaign-id: campaign-id, milestone-id: milestone-id }
        (merge milestone { withdrawn: true })
      )
      
      (map-set campaigns
        { campaign-id: campaign-id }
        (merge campaign { withdrawn-amount: (+ (get withdrawn-amount campaign) withdrawal-amount) })
      )
      
      ;; Mark as completed if all milestones withdrawn
      (if (is-eq (get completed-milestones campaign) (get milestone-count campaign))
        (map-set campaigns
          { campaign-id: campaign-id }
          (merge campaign { status: status-completed })
        )
        true
      )
      (ok net-amount)
    )
  )
)

;; Pause campaign (admin only, emergency function)
(define-public (pause-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-admin-or-owner) err-unauthorized)
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { status: status-paused })
    )
    (ok true)
  )
)

;; Cancel campaign and enable refunds (admin only)
(define-public (cancel-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-admin-or-owner) err-unauthorized)
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { status: status-cancelled })
    )
    (ok true)
  )
)

;; Claim refund for cancelled campaign
(define-public (claim-refund (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (donation (unwrap! (map-get? donations { campaign-id: campaign-id, donor: tx-sender }) 
        err-no-refund-available))
    )
    (asserts! (is-eq (get status campaign) status-cancelled) err-campaign-not-active)
    (asserts! (not (get refunded donation)) err-already-claimed)
    (asserts! (> (get amount donation) u0) err-no-refund-available)
    
    ;; Transfer refund to donor
    (try! (as-contract (stx-transfer? (get amount donation) tx-sender tx-sender)))
    
    ;; Mark as refunded
    (map-set donations
      { campaign-id: campaign-id, donor: tx-sender }
      (merge donation { refunded: true })
    )
    (ok (get amount donation))
  )
)

;; Update platform fee (owner only)
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= new-fee u10) err-invalid-amount) ;; Max 10%
    (ok (var-set platform-fee-percentage new-fee))
  )
)

;; Read-only Functions

;; Get campaign details
(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

;; Get donation amount for specific donor
(define-read-only (get-donation (campaign-id uint) (donor principal))
  (map-get? donations { campaign-id: campaign-id, donor: donor })
)

;; Get milestone details
(define-read-only (get-milestone (campaign-id uint) (milestone-id uint))
  (map-get? milestones { campaign-id: campaign-id, milestone-id: milestone-id })
)

;; Get vote status
(define-read-only (get-vote (campaign-id uint) (milestone-id uint) (voter principal))
  (map-get? votes { campaign-id: campaign-id, milestone-id: milestone-id, voter: voter })
)

;; Check if address is admin
(define-read-only (is-admin (address principal))
  (default-to false (get active (map-get? admins { admin: address })))
)

;; Get current campaign nonce
(define-read-only (get-campaign-count)
  (ok (var-get campaign-nonce))
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

;; Get total donors for campaign
(define-read-only (get-donor-count-for-campaign (campaign-id uint))
  (default-to u0 (get count (map-get? donor-count { campaign-id: campaign-id })))
)

;; title: fund-relief
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

