(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-RESEARCH-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-FUNDS (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-VOTED (err u105))
(define-constant ERR-VOTING-ENDED (err u106))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u107))
(define-constant ERR-ALREADY-EXECUTED (err u108))
(define-constant ERR-RESEARCHER-NOT-FOUND (err u109))
(define-constant ERR-INVALID-STATUS (err u110))
(define-constant ERR-IP-NOT-FOUND (err u111))

(define-data-var contract-owner principal tx-sender)
(define-data-var total-treasury uint u0)
(define-data-var total-research-funded uint u0)
(define-data-var total-patents-filed uint u0)
(define-data-var governance-threshold uint u6000)
(define-data-var minimum-stake uint u1500)
(define-data-var innovation-fund uint u0)

(define-map researchers principal {
    total-contributions: uint,
    voting-power: uint,
    research-projects: uint,
    reputation-score: uint,
    specialization: (string-ascii 100),
    joined-at: uint,
    patents-filed: uint
})

(define-map biotech-research uint {
    lead-researcher: principal,
    title: (string-ascii 150),
    description: (string-ascii 600),
    research-area: (string-ascii 80),
    funding-goal: uint,
    current-funding: uint,
    expected-duration: uint,
    innovation-potential: uint,
    ethics-approval: bool,
    status: (string-ascii 30),
    created-at: uint,
    funded-at: (optional uint),
    completion-deadline: uint,
    ip-generated: uint
})

(define-map research-proposals uint {
    proposer: principal,
    research-id: uint,
    requested-amount: uint,
    votes-for: uint,
    votes-against: uint,
    voting-deadline: uint,
    executed: bool,
    created-at: uint,
    proposal-category: (string-ascii 50)
})

(define-map proposal-votes { proposal-id: uint, voter: principal } {
    vote-weight: uint,
    vote-direction: bool,
    expertise-bonus: uint,
    voted-at: uint
})

(define-map research-milestones uint {
    research-id: uint,
    milestone-title: (string-ascii 120),
    milestone-description: (string-ascii 400),
    funding-release: uint,
    completion-status: bool,
    peer-reviewed: bool,
    verified-by: (optional principal),
    completed-at: (optional uint)
})

(define-map intellectual-property uint {
    research-id: uint,
    ip-type: (string-ascii 50),
    title: (string-ascii 120),
    description: (string-ascii 500),
    inventors: (list 5 principal),
    filing-status: (string-ascii 30),
    commercial-value: uint,
    revenue-share: uint,
    filed-at: uint,
    granted-at: (optional uint)
})

(define-map innovation-assessments uint {
    research-id: uint,
    breakthrough-potential: uint,
    commercial-viability: uint,
    societal-impact: uint,
    technical-feasibility: uint,
    market-readiness: uint,
    assessed-by: principal,
    assessment-date: uint
})

(define-map dao-transactions uint {
    transaction-type: (string-ascii 30),
    amount: uint,
    from-researcher: (optional principal),
    to-researcher: (optional principal),
    research-id: (optional uint),
    timestamp: uint,
    description: (string-ascii 250)
})

(define-map collaboration-networks uint {
    primary-researcher: principal,
    collaborators: (list 10 principal),
    research-focus: (string-ascii 100),
    shared-resources: uint,
    joint-publications: uint,
    created-at: uint,
    status: (string-ascii 20)
})

(define-data-var next-research-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var next-milestone-id uint u1)
(define-data-var next-ip-id uint u1)
(define-data-var next-assessment-id uint u1)
(define-data-var next-transaction-id uint u1)
(define-data-var next-collaboration-id uint u1)

(define-public (register-researcher (specialization (string-ascii 100)))
    (let ((caller tx-sender))
        (if (is-some (map-get? researchers caller))
            (err u100)
            (begin
                (map-set researchers caller {
                    total-contributions: u0,
                    voting-power: u200,
                    research-projects: u0,
                    reputation-score: u150,
                    specialization: specialization,
                    joined-at: stacks-block-height,
                    patents-filed: u0
                })
                (ok true)))))

(define-public (contribute-to-treasury (amount uint))
    (let ((caller tx-sender)
          (researcher-data (unwrap! (map-get? researchers caller) ERR-RESEARCHER-NOT-FOUND))
          (transaction-id (var-get next-transaction-id)))
        (if (< amount u200)
            ERR-INVALID-AMOUNT
            (begin
                (map-set researchers caller {
                    total-contributions: (+ (get total-contributions researcher-data) amount),
                    voting-power: (+ (get voting-power researcher-data) (/ amount u8)),
                    research-projects: (get research-projects researcher-data),
                    reputation-score: (+ (get reputation-score researcher-data) u8),
                    specialization: (get specialization researcher-data),
                    joined-at: (get joined-at researcher-data),
                    patents-filed: (get patents-filed researcher-data)
                })
                (map-set dao-transactions transaction-id {
                    transaction-type: "treasury-contribution",
                    amount: amount,
                    from-researcher: (some caller),
                    to-researcher: none,
                    research-id: none,
                    timestamp: stacks-block-height,
                    description: "Treasury funding contribution"
                })
                (var-set total-treasury (+ (var-get total-treasury) amount))
                (var-set next-transaction-id (+ transaction-id u1))
                (ok amount)))))

(define-public (submit-research-project (title (string-ascii 150)) (description (string-ascii 600)) (research-area (string-ascii 80)) (funding-goal uint) (expected-duration uint) (innovation-potential uint) (completion-deadline uint))
    (let ((research-id (var-get next-research-id))
          (caller tx-sender)
          (researcher-data (unwrap! (map-get? researchers caller) ERR-RESEARCHER-NOT-FOUND)))
        (if (< funding-goal u2000)
            ERR-INVALID-AMOUNT
            (begin
                (map-set biotech-research research-id {
                    lead-researcher: caller,
                    title: title,
                    description: description,
                    research-area: research-area,
                    funding-goal: funding-goal,
                    current-funding: u0,
                    expected-duration: expected-duration,
                    innovation-potential: innovation-potential,
                    ethics-approval: false,
                    status: "submitted",
                    created-at: stacks-block-height,
                    funded-at: none,
                    completion-deadline: completion-deadline,
                    ip-generated: u0
                })
                (map-set researchers caller {
                    total-contributions: (get total-contributions researcher-data),
                    voting-power: (get voting-power researcher-data),
                    research-projects: (+ (get research-projects researcher-data) u1),
                    reputation-score: (+ (get reputation-score researcher-data) u10),
                    specialization: (get specialization researcher-data),
                    joined-at: (get joined-at researcher-data),
                    patents-filed: (get patents-filed researcher-data)
                })
                (var-set next-research-id (+ research-id u1))
                (ok research-id)))))

(define-public (create-funding-proposal (research-id uint) (requested-amount uint) (proposal-category (string-ascii 50)))
    (let ((proposal-id (var-get next-proposal-id))
          (caller tx-sender)
          (researcher-data (unwrap! (map-get? researchers caller) ERR-RESEARCHER-NOT-FOUND))
          (research-data (unwrap! (map-get? biotech-research research-id) ERR-RESEARCH-NOT-FOUND)))
        (if (< (get voting-power researcher-data) (var-get minimum-stake))
            ERR-NOT-AUTHORIZED
            (if (> requested-amount (var-get total-treasury))
                ERR-INSUFFICIENT-FUNDS
                (begin
                    (map-set research-proposals proposal-id {
                        proposer: caller,
                        research-id: research-id,
                        requested-amount: requested-amount,
                        votes-for: u0,
                        votes-against: u0,
                        voting-deadline: (+ stacks-block-height u2016),
                        executed: false,
                        created-at: stacks-block-height,
                        proposal-category: proposal-category
                    })
                    (var-set next-proposal-id (+ proposal-id u1))
                    (ok proposal-id))))))

(define-public (vote-on-research-proposal (proposal-id uint) (vote-for bool))
    (let ((caller tx-sender)
          (researcher-data (unwrap! (map-get? researchers caller) ERR-RESEARCHER-NOT-FOUND))
          (proposal-data (unwrap! (map-get? research-proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
          (research-data (unwrap! (map-get? biotech-research (get research-id proposal-data)) ERR-RESEARCH-NOT-FOUND))
          (vote-key { proposal-id: proposal-id, voter: caller })
          (base-vote-weight (get voting-power researcher-data))
          (expertise-bonus (if (is-eq (get specialization researcher-data) (get research-area research-data)) u50 u0))
          (total-vote-weight (+ base-vote-weight expertise-bonus)))
        (if (is-some (map-get? proposal-votes vote-key))
            ERR-ALREADY-VOTED
            (if (> stacks-block-height (get voting-deadline proposal-data))
                ERR-VOTING-ENDED
                (let ((new-votes-for (if vote-for (+ (get votes-for proposal-data) total-vote-weight) (get votes-for proposal-data)))
                      (new-votes-against (if vote-for (get votes-against proposal-data) (+ (get votes-against proposal-data) total-vote-weight))))
                    (map-set proposal-votes vote-key {
                        vote-weight: total-vote-weight,
                        vote-direction: vote-for,
                        expertise-bonus: expertise-bonus,
                        voted-at: stacks-block-height
                    })
                    (map-set research-proposals proposal-id {
                        proposer: (get proposer proposal-data),
                        research-id: (get research-id proposal-data),
                        requested-amount: (get requested-amount proposal-data),
                        votes-for: new-votes-for,
                        votes-against: new-votes-against,
                        voting-deadline: (get voting-deadline proposal-data),
                        executed: (get executed proposal-data),
                        created-at: (get created-at proposal-data),
                        proposal-category: (get proposal-category proposal-data)
                    })
                    (ok true))))))

(define-public (execute-research-funding (proposal-id uint))
    (let ((caller tx-sender)
          (proposal-data (unwrap! (map-get? research-proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
          (research-data (unwrap! (map-get? biotech-research (get research-id proposal-data)) ERR-RESEARCH-NOT-FOUND))
          (transaction-id (var-get next-transaction-id)))
        (if (get executed proposal-data)
            ERR-ALREADY-EXECUTED
            (if (< (get votes-for proposal-data) (var-get governance-threshold))
                ERR-PROPOSAL-NOT-PASSED
                (if (> stacks-block-height (get voting-deadline proposal-data))
                    (begin
                        (map-set research-proposals proposal-id {
                            proposer: (get proposer proposal-data),
                            research-id: (get research-id proposal-data),
                            requested-amount: (get requested-amount proposal-data),
                            votes-for: (get votes-for proposal-data),
                            votes-against: (get votes-against proposal-data),
                            voting-deadline: (get voting-deadline proposal-data),
                            executed: true,
                            created-at: (get created-at proposal-data),
                            proposal-category: (get proposal-category proposal-data)
                        })
                        (map-set biotech-research (get research-id proposal-data) {
                            lead-researcher: (get lead-researcher research-data),
                            title: (get title research-data),
                            description: (get description research-data),
                            research-area: (get research-area research-data),
                            funding-goal: (get funding-goal research-data),
                            current-funding: (+ (get current-funding research-data) (get requested-amount proposal-data)),
                            expected-duration: (get expected-duration research-data),
                            innovation-potential: (get innovation-potential research-data),
                            ethics-approval: (get ethics-approval research-data),
                            status: "funded",
                            created-at: (get created-at research-data),
                            funded-at: (some stacks-block-height),
                            completion-deadline: (get completion-deadline research-data),
                            ip-generated: (get ip-generated research-data)
                        })
                        (map-set dao-transactions transaction-id {
                            transaction-type: "research-funding",
                            amount: (get requested-amount proposal-data),
                            from-researcher: none,
                            to-researcher: (some (get lead-researcher research-data)),
                            research-id: (some (get research-id proposal-data)),
                            timestamp: stacks-block-height,
                            description: "Research project funding disbursement"
                        })
                        (var-set total-treasury (- (var-get total-treasury) (get requested-amount proposal-data)))
                        (var-set total-research-funded (+ (var-get total-research-funded) u1))
                        (var-set next-transaction-id (+ transaction-id u1))
                        (ok (get requested-amount proposal-data)))
                    ERR-VOTING-ENDED)))))

(define-public (create-research-milestone (research-id uint) (milestone-title (string-ascii 120)) (milestone-description (string-ascii 400)) (funding-release uint))
    (let ((milestone-id (var-get next-milestone-id))
          (caller tx-sender)
          (research-data (unwrap! (map-get? biotech-research research-id) ERR-RESEARCH-NOT-FOUND)))
        (if (not (is-eq caller (get lead-researcher research-data)))
            ERR-NOT-AUTHORIZED
            (begin
                (map-set research-milestones milestone-id {
                    research-id: research-id,
                    milestone-title: milestone-title,
                    milestone-description: milestone-description,
                    funding-release: funding-release,
                    completion-status: false,
                    peer-reviewed: false,
                    verified-by: none,
                    completed-at: none
                })
                (var-set next-milestone-id (+ milestone-id u1))
                (ok milestone-id)))))

(define-public (verify-milestone-completion (milestone-id uint))
    (let ((caller tx-sender)
          (researcher-data (unwrap! (map-get? researchers caller) ERR-RESEARCHER-NOT-FOUND))
          (milestone-data (unwrap! (map-get? research-milestones milestone-id) ERR-PROPOSAL-NOT-FOUND)))
        (if (< (get voting-power researcher-data) u1500)
            ERR-NOT-AUTHORIZED
            (begin
                (map-set research-milestones milestone-id {
                    research-id: (get research-id milestone-data),
                    milestone-title: (get milestone-title milestone-data),
                    milestone-description: (get milestone-description milestone-data),
                    funding-release: (get funding-release milestone-data),
                    completion-status: true,
                    peer-reviewed: true,
                    verified-by: (some caller),
                    completed-at: (some stacks-block-height)
                })
                (ok true)))))

(define-public (file-intellectual-property (research-id uint) (ip-type (string-ascii 50)) (title (string-ascii 120)) (description (string-ascii 500)) (inventors (list 5 principal)) (commercial-value uint) (revenue-share uint))
    (let ((ip-id (var-get next-ip-id))
          (caller tx-sender)
          (research-data (unwrap! (map-get? biotech-research research-id) ERR-RESEARCH-NOT-FOUND))
          (researcher-data (unwrap! (map-get? researchers caller) ERR-RESEARCHER-NOT-FOUND)))
        (if (not (is-eq caller (get lead-researcher research-data)))
            ERR-NOT-AUTHORIZED
            (begin
                (map-set intellectual-property ip-id {
                    research-id: research-id,
                    ip-type: ip-type,
                    title: title,
                    description: description,
                    inventors: inventors,
                    filing-status: "filed",
                    commercial-value: commercial-value,
                    revenue-share: revenue-share,
                    filed-at: stacks-block-height,
                    granted-at: none
                })
                (map-set researchers caller {
                    total-contributions: (get total-contributions researcher-data),
                    voting-power: (+ (get voting-power researcher-data) u100),
                    research-projects: (get research-projects researcher-data),
                    reputation-score: (+ (get reputation-score researcher-data) u25),
                    specialization: (get specialization researcher-data),
                    joined-at: (get joined-at researcher-data),
                    patents-filed: (+ (get patents-filed researcher-data) u1)
                })
                (map-set biotech-research research-id {
                    lead-researcher: (get lead-researcher research-data),
                    title: (get title research-data),
                    description: (get description research-data),
                    research-area: (get research-area research-data),
                    funding-goal: (get funding-goal research-data),
                    current-funding: (get current-funding research-data),
                    expected-duration: (get expected-duration research-data),
                    innovation-potential: (get innovation-potential research-data),
                    ethics-approval: (get ethics-approval research-data),
                    status: (get status research-data),
                    created-at: (get created-at research-data),
                    funded-at: (get funded-at research-data),
                    completion-deadline: (get completion-deadline research-data),
                    ip-generated: (+ (get ip-generated research-data) u1)
                })
                (var-set total-patents-filed (+ (var-get total-patents-filed) u1))
                (var-set next-ip-id (+ ip-id u1))
                (ok ip-id)))))

(define-public (submit-innovation-assessment (research-id uint) (breakthrough-potential uint) (commercial-viability uint) (societal-impact uint) (technical-feasibility uint) (market-readiness uint))
    (let ((assessment-id (var-get next-assessment-id))
          (caller tx-sender)
          (researcher-data (unwrap! (map-get? researchers caller) ERR-RESEARCHER-NOT-FOUND))
          (research-data (unwrap! (map-get? biotech-research research-id) ERR-RESEARCH-NOT-FOUND)))
        (if (< (get reputation-score researcher-data) u300)
            ERR-NOT-AUTHORIZED
            (begin
                (map-set innovation-assessments assessment-id {
                    research-id: research-id,
                    breakthrough-potential: breakthrough-potential,
                    commercial-viability: commercial-viability,
                    societal-impact: societal-impact,
                    technical-feasibility: technical-feasibility,
                    market-readiness: market-readiness,
                    assessed-by: caller,
                    assessment-date: stacks-block-height
                })
                (var-set next-assessment-id (+ assessment-id u1))
                (ok assessment-id)))))

(define-public (create-collaboration-network (collaborators (list 10 principal)) (research-focus (string-ascii 100)) (shared-resources uint))
    (let ((collaboration-id (var-get next-collaboration-id))
          (caller tx-sender)
          (researcher-data (unwrap! (map-get? researchers caller) ERR-RESEARCHER-NOT-FOUND)))
        (if (< (get reputation-score researcher-data) u200)
            ERR-NOT-AUTHORIZED
            (begin
                (map-set collaboration-networks collaboration-id {
                    primary-researcher: caller,
                    collaborators: collaborators,
                    research-focus: research-focus,
                    shared-resources: shared-resources,
                    joint-publications: u0,
                    created-at: stacks-block-height,
                    status: "active"
                })
                (var-set next-collaboration-id (+ collaboration-id u1))
                (ok collaboration-id)))))

(define-public (update-governance-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set governance-threshold new-threshold)
        (ok true)))

(define-public (allocate-innovation-fund (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (<= amount (var-get innovation-fund)) ERR-INSUFFICIENT-FUNDS)
        (var-set innovation-fund (- (var-get innovation-fund) amount))
        (ok true)))

(define-read-only (get-researcher-data (researcher principal))
    (map-get? researchers researcher))

(define-read-only (get-research-data (research-id uint))
    (map-get? biotech-research research-id))

(define-read-only (get-proposal-data (proposal-id uint))
    (map-get? research-proposals proposal-id))

(define-read-only (get-milestone-data (milestone-id uint))
    (map-get? research-milestones milestone-id))

(define-read-only (get-ip-data (ip-id uint))
    (map-get? intellectual-property ip-id))

(define-read-only (get-assessment-data (assessment-id uint))
    (map-get? innovation-assessments assessment-id))

(define-read-only (get-collaboration-data (collaboration-id uint))
    (map-get? collaboration-networks collaboration-id))

(define-read-only (get-dao-stats)
    {
        total-treasury: (var-get total-treasury),
        total-research-funded: (var-get total-research-funded),
        total-patents-filed: (var-get total-patents-filed),
        governance-threshold: (var-get governance-threshold),
        minimum-stake: (var-get minimum-stake),
        innovation-fund: (var-get innovation-fund)
    })

(define-read-only (get-research-funding-status (research-id uint))
    (match (map-get? biotech-research research-id)
        research-data (ok {
            current-funding: (get current-funding research-data),
            funding-goal: (get funding-goal research-data),
            funding-percentage: (/ (* (get current-funding research-data) u10000) (get funding-goal research-data)),
            status: (get status research-data)
        })
        ERR-RESEARCH-NOT-FOUND))

(define-read-only (calculate-researcher-influence (researcher principal))
    (match (map-get? researchers researcher)
        researcher-data (ok (+ (get voting-power researcher-data) (get reputation-score researcher-data)))
        ERR-RESEARCHER-NOT-FOUND))

(define-read-only (get-proposal-vote (proposal-id uint) (voter principal))
    (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))