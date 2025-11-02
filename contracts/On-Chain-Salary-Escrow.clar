(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_CONTRACT_NOT_FOUND (err u102))
(define-constant ERR_MILESTONE_NOT_FOUND (err u103))
(define-constant ERR_MILESTONE_ALREADY_COMPLETED (err u104))
(define-constant ERR_INSUFFICIENT_FUNDS (err u105))
(define-constant ERR_CONTRACT_ALREADY_EXISTS (err u106))
(define-constant ERR_INVALID_MILESTONE (err u107))
(define-constant ERR_CONTRACT_COMPLETED (err u108))

(define-constant ERR_TEMPLATE_NOT_FOUND (err u200))
(define-constant ERR_TEMPLATE_ALREADY_EXISTS (err u201))
(define-constant ERR_INVALID_TEMPLATE (err u202))
(define-constant ERR_BULK_CREATION_FAILED (err u203))
(define-constant ERR_TEMPLATE_UNAUTHORIZED (err u204))

(define-constant ERR_DISPUTE_NOT_FOUND (err u109))
(define-constant ERR_DISPUTE_ALREADY_EXISTS (err u110))
(define-constant ERR_DISPUTE_COOLDOWN_ACTIVE (err u111))
(define-constant ERR_MILESTONE_NOT_DISPUTED (err u112))
(define-constant DISPUTE_COOLDOWN_BLOCKS u2016)

(define-constant ERR_INVALID_MODIFIER (err u400))
(define-constant ERR_MODIFIER_AFTER_APPROVAL (err u401))
(define-constant MIN_MODIFIER u50)
(define-constant MAX_MODIFIER u200)

(define-constant ERR_INVALID_RATING (err u300))
(define-constant ERR_RATING_ALREADY_EXISTS (err u301))
(define-constant ERR_MILESTONE_NOT_APPROVED (err u302))
(define-constant MIN_RATING u1)
(define-constant MAX_RATING u5)

(define-constant ERR_GRACE_PERIOD_ACTIVE (err u113))
(define-constant ERR_MILESTONE_NOT_COMPLETED (err u114))
(define-constant DEFAULT_GRACE_PERIOD_BLOCKS u1008)

(define-map salary-contracts
  { contract-id: uint }
  {
    employer: principal,
    employee: principal,
    total-amount: uint,
    amount-per-milestone: uint,
    total-milestones: uint,
    completed-milestones: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map milestones
  { contract-id: uint, milestone-id: uint }
  {
    description: (string-ascii 256),
    amount: uint,
    is-completed: bool,
    completed-at: (optional uint),
    approved-by-employer: bool
  }
)

(define-data-var next-contract-id uint u1)

(define-public (create-salary-contract 
  (employee principal) 
  (total-amount uint) 
  (milestone-count uint)
  (milestone-descriptions (list 10 (string-ascii 256))))
  (let (
    (contract-id (var-get next-contract-id))
    (amount-per-milestone (/ total-amount milestone-count))
  )
    (asserts! (> total-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (> milestone-count u0) ERR_INVALID_MILESTONE)
    (asserts! (<= milestone-count u10) ERR_INVALID_MILESTONE)
    (asserts! (is-none (map-get? salary-contracts { contract-id: contract-id })) ERR_CONTRACT_ALREADY_EXISTS)
    
    (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
    
    (map-set salary-contracts
      { contract-id: contract-id }
      {
        employer: tx-sender,
        employee: employee,
        total-amount: total-amount,
        amount-per-milestone: amount-per-milestone,
        total-milestones: milestone-count,
        completed-milestones: u0,
        created-at: stacks-block-height,
        is-active: true
      }
    )
    
    (map create-milestone-entry 
      milestone-descriptions
      (generate-milestone-ids milestone-count contract-id))
    
    (var-set next-contract-id (+ contract-id u1))
    (ok contract-id)
  )
)

(define-private (create-milestone-entry (description (string-ascii 256)) (data { milestone-id: uint, contract-id: uint, amount: uint }))
  (map-set milestones
    { contract-id: (get contract-id data), milestone-id: (get milestone-id data) }
    {
      description: description,
      amount: (get amount data),
      is-completed: false,
      completed-at: none,
      approved-by-employer: false
    }
  )
)

(define-private (generate-milestone-ids (count uint) (contract-id uint))
  (let (
    (contract-data (unwrap-panic (map-get? salary-contracts { contract-id: contract-id })))
    (amount-per-milestone (get amount-per-milestone contract-data))
  )
    (if (is-eq count u1)
      (list { milestone-id: u1, contract-id: contract-id, amount: amount-per-milestone })
      (if (is-eq count u2)
        (list 
          { milestone-id: u1, contract-id: contract-id, amount: amount-per-milestone }
          { milestone-id: u2, contract-id: contract-id, amount: amount-per-milestone })
        (if (is-eq count u3)
          (list 
            { milestone-id: u1, contract-id: contract-id, amount: amount-per-milestone }
            { milestone-id: u2, contract-id: contract-id, amount: amount-per-milestone }
            { milestone-id: u3, contract-id: contract-id, amount: amount-per-milestone })
          (if (is-eq count u4)
            (list 
              { milestone-id: u1, contract-id: contract-id, amount: amount-per-milestone }
              { milestone-id: u2, contract-id: contract-id, amount: amount-per-milestone }
              { milestone-id: u3, contract-id: contract-id, amount: amount-per-milestone }
              { milestone-id: u4, contract-id: contract-id, amount: amount-per-milestone })
            (list 
              { milestone-id: u1, contract-id: contract-id, amount: amount-per-milestone }
              { milestone-id: u2, contract-id: contract-id, amount: amount-per-milestone }
              { milestone-id: u3, contract-id: contract-id, amount: amount-per-milestone }
              { milestone-id: u4, contract-id: contract-id, amount: amount-per-milestone }
              { milestone-id: u5, contract-id: contract-id, amount: amount-per-milestone })))))
  )
)

(define-public (complete-milestone (contract-id uint) (milestone-id uint))
  (let (
    (contract-data (unwrap! (map-get? salary-contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
    (milestone-data (unwrap! (map-get? milestones { contract-id: contract-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get employee contract-data)) ERR_UNAUTHORIZED)
    (asserts! (get is-active contract-data) ERR_CONTRACT_COMPLETED)
    (asserts! (not (get is-completed milestone-data)) ERR_MILESTONE_ALREADY_COMPLETED)
    
    (map-set milestones
      { contract-id: contract-id, milestone-id: milestone-id }
      (merge milestone-data {
        is-completed: true,
        completed-at: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

(define-public (approve-milestone (contract-id uint) (milestone-id uint))
  (let (
    (contract-data (unwrap! (map-get? salary-contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
    (milestone-data (unwrap! (map-get? milestones { contract-id: contract-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get employer contract-data)) ERR_UNAUTHORIZED)
    (asserts! (get is-active contract-data) ERR_CONTRACT_COMPLETED)
    (asserts! (get is-completed milestone-data) ERR_MILESTONE_ALREADY_COMPLETED)
    (asserts! (not (get approved-by-employer milestone-data)) ERR_MILESTONE_ALREADY_COMPLETED)
    
    (try! (as-contract (stx-transfer? (get amount milestone-data) tx-sender (get employee contract-data))))
    
    (map-set milestones
      { contract-id: contract-id, milestone-id: milestone-id }
      (merge milestone-data {
        approved-by-employer: true
      })
    )
    
    (let (
      (new-completed-count (+ (get completed-milestones contract-data) u1))
    )
      (map-set salary-contracts
        { contract-id: contract-id }
        (merge contract-data {
          completed-milestones: new-completed-count,
          is-active: (< new-completed-count (get total-milestones contract-data))
        })
      )
    )
    (ok true)
  )
)

(define-public (cancel-contract (contract-id uint))
  (let (
    (contract-data (unwrap! (map-get? salary-contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
    (remaining-amount (* (get amount-per-milestone contract-data) 
                        (- (get total-milestones contract-data) (get completed-milestones contract-data))))
  )
    (asserts! (is-eq tx-sender (get employer contract-data)) ERR_UNAUTHORIZED)
    (asserts! (get is-active contract-data) ERR_CONTRACT_COMPLETED)
    
    (try! (as-contract (stx-transfer? remaining-amount tx-sender (get employer contract-data))))
    
    (map-set salary-contracts
      { contract-id: contract-id }
      (merge contract-data { is-active: false })
    )
    (ok remaining-amount)
  )
)

(define-read-only (get-contract (contract-id uint))
  (map-get? salary-contracts { contract-id: contract-id })
)

(define-read-only (get-milestone (contract-id uint) (milestone-id uint))
  (map-get? milestones { contract-id: contract-id, milestone-id: milestone-id })
)

(define-read-only (get-contract-balance (contract-id uint))
  (match (map-get? salary-contracts { contract-id: contract-id })
    contract-data 
    (let (
      (remaining-milestones (- (get total-milestones contract-data) (get completed-milestones contract-data)))
    )
      (ok (* (get amount-per-milestone contract-data) remaining-milestones))
    )
    ERR_CONTRACT_NOT_FOUND
  )
)

(define-read-only (get-next-contract-id)
  (var-get next-contract-id)
)

(define-read-only (is-employee-of-contract (contract-id uint) (user principal))
  (match (map-get? salary-contracts { contract-id: contract-id })
    contract-data (is-eq user (get employee contract-data))
    false
  )
)

(define-read-only (is-employer-of-contract (contract-id uint) (user principal))
  (match (map-get? salary-contracts { contract-id: contract-id })
    contract-data (is-eq user (get employer contract-data))
    false
  )
)


(define-map milestone-disputes
  { contract-id: uint, milestone-id: uint }
  {
    disputing-party: principal,
    dispute-type: (string-ascii 20),
    created-at: uint,
    resolution-deadline: uint,
    is-resolved: bool,
    resolved-at: (optional uint),
    resolved-in-favor-of: (optional principal)
  }
)

(define-public (initiate-dispute (contract-id uint) (milestone-id uint) (dispute-type (string-ascii 20)))
  (let (
    (contract-data (unwrap! (map-get? salary-contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
    (milestone-data (unwrap! (map-get? milestones { contract-id: contract-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
    (dispute-key { contract-id: contract-id, milestone-id: milestone-id })
  )
    (asserts! (get is-active contract-data) ERR_CONTRACT_COMPLETED)
    (asserts! (or (is-eq tx-sender (get employer contract-data)) (is-eq tx-sender (get employee contract-data))) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? milestone-disputes dispute-key)) ERR_DISPUTE_ALREADY_EXISTS)
    (asserts! (get is-completed milestone-data) ERR_MILESTONE_NOT_FOUND)
    
    (map-set milestone-disputes
      dispute-key
      {
        disputing-party: tx-sender,
        dispute-type: dispute-type,
        created-at: stacks-block-height,
        resolution-deadline: (+ stacks-block-height DISPUTE_COOLDOWN_BLOCKS),
        is-resolved: false,
        resolved-at: none,
        resolved-in-favor-of: none
      }
    )
    (ok true)
  )
)

(define-public (resolve-dispute (contract-id uint) (milestone-id uint))
  (let (
    (contract-data (unwrap! (map-get? salary-contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
    (milestone-data (unwrap! (map-get? milestones { contract-id: contract-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
    (dispute-key { contract-id: contract-id, milestone-id: milestone-id })
    (dispute-data (unwrap! (map-get? milestone-disputes dispute-key) ERR_DISPUTE_NOT_FOUND))
  )
    (asserts! (not (get is-resolved dispute-data)) ERR_DISPUTE_NOT_FOUND)
    (asserts! (>= stacks-block-height (get resolution-deadline dispute-data)) ERR_DISPUTE_COOLDOWN_ACTIVE)
    
    (try! (as-contract (stx-transfer? (get amount milestone-data) tx-sender (get employee contract-data))))
    
    (map-set milestone-disputes
      dispute-key
      (merge dispute-data {
        is-resolved: true,
        resolved-at: (some stacks-block-height),
        resolved-in-favor-of: (some (get employee contract-data))
      })
    )
    
    (map-set milestones
      { contract-id: contract-id, milestone-id: milestone-id }
      (merge milestone-data { approved-by-employer: true })
    )
    
    (let (
      (new-completed-count (+ (get completed-milestones contract-data) u1))
    )
      (map-set salary-contracts
        { contract-id: contract-id }
        (merge contract-data {
          completed-milestones: new-completed-count,
          is-active: (< new-completed-count (get total-milestones contract-data))
        })
      )
    )
    (ok true)
  )
)

(define-read-only (get-dispute (contract-id uint) (milestone-id uint))
  (map-get? milestone-disputes { contract-id: contract-id, milestone-id: milestone-id })
)

(define-read-only (is-dispute-resolvable (contract-id uint) (milestone-id uint))
  (match (map-get? milestone-disputes { contract-id: contract-id, milestone-id: milestone-id })
    dispute-data (and (not (get is-resolved dispute-data)) (>= stacks-block-height (get resolution-deadline dispute-data)))
    false
  )
)

(define-map contract-templates
  { template-id: uint }
  {
    creator: principal,
    name: (string-ascii 64),
    base-amount: uint,
    milestone-count: uint,
    milestone-descriptions: (list 10 (string-ascii 256)),
    created-at: uint,
    usage-count: uint
  }
)

(define-data-var next-template-id uint u1)

(define-public (create-template 
  (name (string-ascii 64))
  (base-amount uint)
  (milestone-count uint)
  (milestone-descriptions (list 10 (string-ascii 256))))
  (let (
    (template-id (var-get next-template-id))
  )
    (asserts! (> base-amount u0) ERR_INVALID_TEMPLATE)
    (asserts! (> milestone-count u0) ERR_INVALID_TEMPLATE)
    (asserts! (<= milestone-count u10) ERR_INVALID_TEMPLATE)
    (asserts! (is-none (map-get? contract-templates { template-id: template-id })) ERR_TEMPLATE_ALREADY_EXISTS)
    
    (map-set contract-templates
      { template-id: template-id }
      {
        creator: tx-sender,
        name: name,
        base-amount: base-amount,
        milestone-count: milestone-count,
        milestone-descriptions: milestone-descriptions,
        created-at: stacks-block-height,
        usage-count: u0
      }
    )
    
    (var-set next-template-id (+ template-id u1))
    (ok template-id)
  )
)

(define-public (bulk-create-from-template
  (template-id uint)
  (employees (list 5 principal))
  (salary-multipliers (list 5 uint)))
  (let (
    (template-data (unwrap! (map-get? contract-templates { template-id: template-id }) ERR_TEMPLATE_NOT_FOUND))
    (employee-count (len employees))
  )
    (asserts! (is-eq employee-count (len salary-multipliers)) ERR_INVALID_TEMPLATE)
    (asserts! (> employee-count u0) ERR_INVALID_TEMPLATE)
    
    (map-set contract-templates
      { template-id: template-id }
      (merge template-data { usage-count: (+ (get usage-count template-data) employee-count) })
    )
    
    (ok (fold create-single-contract 
      employees 
      { template: template-data, multipliers: salary-multipliers, results: (list), index: u0 }))
  )
)

(define-private (create-single-contract 
  (employee principal) 
  (acc { template: { creator: principal, name: (string-ascii 64), base-amount: uint, milestone-count: uint, milestone-descriptions: (list 10 (string-ascii 256)), created-at: uint, usage-count: uint }, multipliers: (list 5 uint), results: (list 5 uint), index: uint }))
  (let (
    (template-data (get template acc))
    (multiplier (unwrap-panic (element-at (get multipliers acc) (get index acc))))
    (total-amount (* (get base-amount template-data) multiplier))
    (contract-id (var-get next-contract-id))
    (amount-per-milestone (/ total-amount (get milestone-count template-data)))
  )
    (unwrap-panic (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
    
    (map-set salary-contracts
      { contract-id: contract-id }
      {
        employer: tx-sender,
        employee: employee,
        total-amount: total-amount,
        amount-per-milestone: amount-per-milestone,
        total-milestones: (get milestone-count template-data),
        completed-milestones: u0,
        created-at: stacks-block-height,
        is-active: true
      }
    )
    
    (map create-milestone-entry 
      (get milestone-descriptions template-data)
      (generate-milestone-ids (get milestone-count template-data) contract-id))
    
    (var-set next-contract-id (+ contract-id u1))
    
    (merge acc { 
      results: (unwrap-panic (as-max-len? (append (get results acc) contract-id) u5)),
      index: (+ (get index acc) u1)
    })
  )
)

(define-read-only (get-template (template-id uint))
  (map-get? contract-templates { template-id: template-id })
)

(define-read-only (get-next-template-id)
  (var-get next-template-id)
)



(define-map milestone-ratings
  { contract-id: uint, milestone-id: uint }
  {
    rating: uint,
    feedback: (string-ascii 256),
    rated-at: uint,
    rated-by: principal
  }
)

(define-map employee-stats
  { employee: principal }
  {
    total-ratings: uint,
    rating-sum: uint,
    total-milestones: uint
  }
)


(define-public (rate-milestone 
  (contract-id uint) 
  (milestone-id uint) 
  (rating uint) 
  (feedback (string-ascii 256)))
  (let (
    (contract-data (unwrap! (map-get? salary-contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
    (milestone-data (unwrap! (map-get? milestones { contract-id: contract-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
    (rating-key { contract-id: contract-id, milestone-id: milestone-id })
    (employee (get employee contract-data))
  )
    (asserts! (is-eq tx-sender (get employer contract-data)) ERR_UNAUTHORIZED)
    (asserts! (get approved-by-employer milestone-data) ERR_MILESTONE_NOT_APPROVED)
    (asserts! (and (>= rating MIN_RATING) (<= rating MAX_RATING)) ERR_INVALID_RATING)
    (asserts! (is-none (map-get? milestone-ratings rating-key)) ERR_RATING_ALREADY_EXISTS)
    
    (map-set milestone-ratings
      rating-key
      {
        rating: rating,
        feedback: feedback,
        rated-at: stacks-block-height,
        rated-by: tx-sender
      }
    )
    
    (let (
      (current-stats (default-to 
        { total-ratings: u0, rating-sum: u0, total-milestones: u0 }
        (map-get? employee-stats { employee: employee })))
    )
      (map-set employee-stats
        { employee: employee }
        {
          total-ratings: (+ (get total-ratings current-stats) u1),
          rating-sum: (+ (get rating-sum current-stats) rating),
          total-milestones: (+ (get total-milestones current-stats) u1)
        }
      )
    )
    (ok true)
  )
)

(define-read-only (get-milestone-rating (contract-id uint) (milestone-id uint))
  (map-get? milestone-ratings { contract-id: contract-id, milestone-id: milestone-id })
)

(define-read-only (get-employee-average-rating (employee principal))
  (match (map-get? employee-stats { employee: employee })
    stats (if (> (get total-ratings stats) u0)
      (ok (/ (get rating-sum stats) (get total-ratings stats)))
      (ok u0))
    (ok u0)
  )
)

(define-read-only (get-employee-stats (employee principal))
  (map-get? employee-stats { employee: employee })
)

(define-map auto-payment-config
  { contract-id: uint }
  {
    grace-period-blocks: uint,
    auto-payment-enabled: bool
  }
)

(define-public (configure-auto-payment (contract-id uint) (grace-period-blocks uint) (enabled bool))
  (let (
    (contract-data (unwrap! (map-get? salary-contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get employer contract-data)) ERR_UNAUTHORIZED)
    (asserts! (>= grace-period-blocks u144) ERR_INVALID_AMOUNT)
    (map-set auto-payment-config
      { contract-id: contract-id }
      { grace-period-blocks: grace-period-blocks, auto-payment-enabled: enabled }
    )
    (ok true)
  )
)

(define-public (auto-claim-milestone (contract-id uint) (milestone-id uint))
  (let (
    (contract-data (unwrap! (map-get? salary-contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
    (milestone-data (unwrap! (map-get? milestones { contract-id: contract-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
    (config (default-to { grace-period-blocks: DEFAULT_GRACE_PERIOD_BLOCKS, auto-payment-enabled: true }
                         (map-get? auto-payment-config { contract-id: contract-id })))
    (completed-at-block (unwrap! (get completed-at milestone-data) ERR_MILESTONE_NOT_COMPLETED))
    (grace-deadline (+ completed-at-block (get grace-period-blocks config)))
  )
    (asserts! (is-eq tx-sender (get employee contract-data)) ERR_UNAUTHORIZED)
    (asserts! (get is-active contract-data) ERR_CONTRACT_COMPLETED)
    (asserts! (get is-completed milestone-data) ERR_MILESTONE_NOT_COMPLETED)
    (asserts! (not (get approved-by-employer milestone-data)) ERR_MILESTONE_ALREADY_COMPLETED)
    (asserts! (get auto-payment-enabled config) ERR_UNAUTHORIZED)
    (asserts! (>= stacks-block-height grace-deadline) ERR_GRACE_PERIOD_ACTIVE)
    
    (try! (as-contract (stx-transfer? (get amount milestone-data) tx-sender (get employee contract-data))))
    
    (map-set milestones
      { contract-id: contract-id, milestone-id: milestone-id }
      (merge milestone-data { approved-by-employer: true })
    )
    
    (let (
      (new-completed-count (+ (get completed-milestones contract-data) u1))
    )
      (map-set salary-contracts
        { contract-id: contract-id }
        (merge contract-data {
          completed-milestones: new-completed-count,
          is-active: (< new-completed-count (get total-milestones contract-data))
        })
      )
    )
    (ok true)
  )
)

(define-read-only (is-milestone-auto-claimable (contract-id uint) (milestone-id uint))
  (match (map-get? milestones { contract-id: contract-id, milestone-id: milestone-id })
    milestone-data (match (get completed-at milestone-data)
      completed-block (let (
        (config (default-to { grace-period-blocks: DEFAULT_GRACE_PERIOD_BLOCKS, auto-payment-enabled: true }
                           (map-get? auto-payment-config { contract-id: contract-id })))
      )
        (and (get is-completed milestone-data)
             (not (get approved-by-employer milestone-data))
             (get auto-payment-enabled config)
             (>= stacks-block-height (+ completed-block (get grace-period-blocks config)))))
      false)
    false
  )
)


(define-map milestone-modifiers
  { contract-id: uint, milestone-id: uint }
  {
    modifier: uint,
    reason: (string-ascii 128),
    set-at: uint,
    set-by: principal
  }
)

(define-public (set-milestone-modifier
  (contract-id uint)
  (milestone-id uint)
  (modifier uint)
  (reason (string-ascii 128)))
  (let (
    (contract-data (unwrap! (map-get? salary-contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
    (milestone-data (unwrap! (map-get? milestones { contract-id: contract-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get employer contract-data)) ERR_UNAUTHORIZED)
    (asserts! (get is-active contract-data) ERR_CONTRACT_COMPLETED)
    (asserts! (not (get approved-by-employer milestone-data)) ERR_MODIFIER_AFTER_APPROVAL)
    (asserts! (and (>= modifier MIN_MODIFIER) (<= modifier MAX_MODIFIER)) ERR_INVALID_MODIFIER)
    
    (map-set milestone-modifiers
      { contract-id: contract-id, milestone-id: milestone-id }
      {
        modifier: modifier,
        reason: reason,
        set-at: stacks-block-height,
        set-by: tx-sender
      }
    )
    (ok true)
  )
)

(define-public (approve-milestone-with-modifier (contract-id uint) (milestone-id uint))
  (let (
    (contract-data (unwrap! (map-get? salary-contracts { contract-id: contract-id }) ERR_CONTRACT_NOT_FOUND))
    (milestone-data (unwrap! (map-get? milestones { contract-id: contract-id, milestone-id: milestone-id }) ERR_MILESTONE_NOT_FOUND))
    (base-amount (get amount milestone-data))
    (modifier-data (map-get? milestone-modifiers { contract-id: contract-id, milestone-id: milestone-id }))
    (final-amount (match modifier-data
      mod-info (/ (* base-amount (get modifier mod-info)) u100)
      base-amount))
  )
    (asserts! (is-eq tx-sender (get employer contract-data)) ERR_UNAUTHORIZED)
    (asserts! (get is-active contract-data) ERR_CONTRACT_COMPLETED)
    (asserts! (get is-completed milestone-data) ERR_MILESTONE_ALREADY_COMPLETED)
    (asserts! (not (get approved-by-employer milestone-data)) ERR_MILESTONE_ALREADY_COMPLETED)
    
    (try! (as-contract (stx-transfer? final-amount tx-sender (get employee contract-data))))
    
    (map-set milestones
      { contract-id: contract-id, milestone-id: milestone-id }
      (merge milestone-data { approved-by-employer: true })
    )
    
    (let (
      (new-completed-count (+ (get completed-milestones contract-data) u1))
    )
      (map-set salary-contracts
        { contract-id: contract-id }
        (merge contract-data {
          completed-milestones: new-completed-count,
          is-active: (< new-completed-count (get total-milestones contract-data))
        })
      )
    )
    (ok final-amount)
  )
)

(define-read-only (get-milestone-modifier (contract-id uint) (milestone-id uint))
  (map-get? milestone-modifiers { contract-id: contract-id, milestone-id: milestone-id })
)

(define-read-only (calculate-adjusted-amount (contract-id uint) (milestone-id uint))
  (match (map-get? milestones { contract-id: contract-id, milestone-id: milestone-id })
    milestone-data (let (
      (base-amount (get amount milestone-data))
      (modifier-data (map-get? milestone-modifiers { contract-id: contract-id, milestone-id: milestone-id }))
    )
      (ok (match modifier-data
        mod-info (/ (* base-amount (get modifier mod-info)) u100)
        base-amount)))
    ERR_MILESTONE_NOT_FOUND
  )
)