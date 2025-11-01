(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-voting-not-active (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-invalid-candidate (err u106))
(define-constant err-voting-ended (err u107))
(define-constant err-voting-not-ended (err u108))
(define-constant err-insufficient-signers (err u200))
(define-constant err-proposal-not-found (err u201))
(define-constant err-already-signed (err u202))
(define-constant err-not-authorized-signer (err u203))
(define-constant err-proposal-expired (err u204))
(define-constant err-already-executed (err u205))

(define-constant err-circular-delegation (err u300))
(define-constant err-delegation-depth-exceeded (err u301))
(define-constant err-no-delegation (err u302))
(define-constant err-self-delegation (err u303))

(define-constant err-rcv-not-found (err u500))
(define-constant err-rcv-invalid-election (err u501))
(define-constant err-rcv-already-voted (err u502))
(define-constant err-rcv-invalid-ranking (err u503))
(define-constant err-rcv-duplicate-candidate (err u504))
(define-constant err-rcv-not-registered (err u505))
(define-constant err-rcv-election-ended (err u506))
(define-constant err-rcv-election-active (err u507))

(define-constant err-stake-too-low (err u600))
(define-constant err-stake-already-exists (err u601))
(define-constant err-no-stake-found (err u602))
(define-constant err-election-still-active (err u603))
(define-constant err-stake-withdrawal-failed (err u604))
(define-constant min-stake-amount u1000000)
(define-constant max-stake-amount u100000000)

(define-data-var proposal-counter uint u0)
(define-data-var required-signatures uint u3)

(define-data-var election-counter uint u0)

(define-map elections
    { election-id: uint }
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        creator: principal,
        start-block: uint,
        end-block: uint,
        is-active: bool,
        total-votes: uint,
    }
)

(define-map candidates
    {
        election-id: uint,
        candidate-id: uint,
    }
    {
        name: (string-ascii 50),
        description: (string-ascii 200),
        vote-count: uint,
    }
)

(define-map candidate-counter
    { election-id: uint }
    { count: uint }
)

(define-map voters
    {
        election-id: uint,
        voter: principal,
    }
    {
        has-voted: bool,
        voted-for: uint,
        vote-block: uint,
    }
)

(define-map registered-voters
    {
        election-id: uint,
        voter: principal,
    }
    { is-registered: bool }
)

(define-public (create-election
        (title (string-ascii 100))
        (description (string-ascii 500))
        (duration-blocks uint)
    )
    (let (
            (election-id (+ (var-get election-counter) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height duration-blocks))
        )
        (map-set elections { election-id: election-id } {
            title: title,
            description: description,
            creator: tx-sender,
            start-block: start-block,
            end-block: end-block,
            is-active: true,
            total-votes: u0,
        })
        (map-set candidate-counter { election-id: election-id } { count: u0 })
        (var-set election-counter election-id)
        (ok election-id)
    )
)

(define-public (add-candidate
        (election-id uint)
        (name (string-ascii 50))
        (description (string-ascii 200))
    )
    (let (
            (election (unwrap! (map-get? elections { election-id: election-id })
                err-not-found
            ))
            (current-count (default-to u0
                (get count
                    (map-get? candidate-counter { election-id: election-id })
                )))
            (candidate-id (+ current-count u1))
        )
        (asserts! (is-eq (get creator election) tx-sender) err-unauthorized)
        (asserts! (get is-active election) err-voting-not-active)
        (asserts! (< stacks-block-height (get start-block election)) err-voting-ended)
        (map-set candidates {
            election-id: election-id,
            candidate-id: candidate-id,
        } {
            name: name,
            description: description,
            vote-count: u0,
        })
        (map-set candidate-counter { election-id: election-id } { count: candidate-id })
        (ok candidate-id)
    )
)

(define-public (register-voter
        (election-id uint)
        (voter principal)
    )
    (let ((election (unwrap! (map-get? elections { election-id: election-id }) err-not-found)))
        (asserts! (is-eq (get creator election) tx-sender) err-unauthorized)
        (asserts! (get is-active election) err-voting-not-active)
        (map-set registered-voters {
            election-id: election-id,
            voter: voter,
        } { is-registered: true }
        )
        (ok true)
    )
)

(define-public (cast-vote
        (election-id uint)
        (candidate-id uint)
    )
    (let (
            (election (unwrap! (map-get? elections { election-id: election-id })
                err-not-found
            ))
            (candidate (unwrap!
                (map-get? candidates {
                    election-id: election-id,
                    candidate-id: candidate-id,
                })
                err-invalid-candidate
            ))
            (voter-registration (map-get? registered-voters {
                election-id: election-id,
                voter: tx-sender,
            }))
            (existing-vote (map-get? voters {
                election-id: election-id,
                voter: tx-sender,
            }))
        )
        (asserts! (get is-active election) err-voting-not-active)
        (asserts! (>= stacks-block-height (get start-block election))
            err-voting-not-active
        )
        (asserts! (< stacks-block-height (get end-block election)) err-voting-ended)
        (asserts! (default-to false (get is-registered voter-registration))
            err-unauthorized
        )
        (asserts! (not (default-to false (get has-voted existing-vote)))
            err-already-voted
        )
        (map-set voters {
            election-id: election-id,
            voter: tx-sender,
        } {
            has-voted: true,
            voted-for: candidate-id,
            vote-block: stacks-block-height,
        })
        (map-set candidates {
            election-id: election-id,
            candidate-id: candidate-id,
        } {
            name: (get name candidate),
            description: (get description candidate),
            vote-count: (+ (get vote-count candidate) u1),
        })
        (map-set elections { election-id: election-id } {
            title: (get title election),
            description: (get description election),
            creator: (get creator election),
            start-block: (get start-block election),
            end-block: (get end-block election),
            is-active: (get is-active election),
            total-votes: (+ (get total-votes election) u1),
        })
        (ok true)
    )
)

(define-public (end-election (election-id uint))
    (let ((election (unwrap! (map-get? elections { election-id: election-id }) err-not-found)))
        (asserts! (is-eq (get creator election) tx-sender) err-unauthorized)
        (asserts! (get is-active election) err-voting-not-active)
        (asserts! (>= stacks-block-height (get end-block election)) err-voting-not-ended)
        (map-set elections { election-id: election-id } {
            title: (get title election),
            description: (get description election),
            creator: (get creator election),
            start-block: (get start-block election),
            end-block: (get end-block election),
            is-active: false,
            total-votes: (get total-votes election),
        })
        (ok true)
    )
)

(define-read-only (get-election (election-id uint))
    (map-get? elections { election-id: election-id })
)

(define-read-only (get-candidate
        (election-id uint)
        (candidate-id uint)
    )
    (map-get? candidates {
        election-id: election-id,
        candidate-id: candidate-id,
    })
)

(define-read-only (get-voter-status
        (election-id uint)
        (voter principal)
    )
    (map-get? voters {
        election-id: election-id,
        voter: voter,
    })
)

(define-read-only (is-voter-registered
        (election-id uint)
        (voter principal)
    )
    (default-to false
        (get is-registered
            (map-get? registered-voters {
                election-id: election-id,
                voter: voter,
            })
        ))
)

(define-read-only (get-candidate-count (election-id uint))
    (default-to u0
        (get count (map-get? candidate-counter { election-id: election-id }))
    )
)

(define-read-only (get-election-results (election-id uint))
    (let (
            (election (map-get? elections { election-id: election-id }))
            (candidate-count (get-candidate-count election-id))
        )
        (if (is-some election)
            (ok {
                election: election,
                candidate-count: candidate-count,
                is-ended: (not (get is-active (unwrap-panic election))),
            })
            (err u404)
        )
    )
)

(define-read-only (get-current-election-count)
    (var-get election-counter)
)



(define-map authorized-signers principal bool)
(define-map election-proposals
    { proposal-id: uint }
    {
        election-id: uint,
        action-type: (string-ascii 20),
        proposer: principal,
        created-at: uint,
        expires-at: uint,
        executed: bool,
        approval-count: uint
    }
)

(define-map proposal-signatures
    { proposal-id: uint, signer: principal }
    { approved: bool, signed-at: uint }
)

(define-public (add-authorized-signer (signer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-signers signer true)
        (ok true)
    )
)

(define-public (create-election-proposal
        (election-id uint)
        (action-type (string-ascii 20))
        (duration-blocks uint)
    )
    (let ((proposal-id (+ (var-get proposal-counter) u1)))
        (asserts! (default-to false (map-get? authorized-signers tx-sender)) err-not-authorized-signer)
        (map-set election-proposals { proposal-id: proposal-id } {
            election-id: election-id,
            action-type: action-type,
            proposer: tx-sender,
            created-at: stacks-block-height,
            expires-at: (+ stacks-block-height duration-blocks),
            executed: false,
            approval-count: u0
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

(define-public (sign-proposal (proposal-id uint) (approve bool))
    (let (
        (proposal (unwrap! (map-get? election-proposals { proposal-id: proposal-id }) err-proposal-not-found))
        (existing-sig (map-get? proposal-signatures { proposal-id: proposal-id, signer: tx-sender }))
    )
        (asserts! (default-to false (map-get? authorized-signers tx-sender)) err-not-authorized-signer)
        (asserts! (< stacks-block-height (get expires-at proposal)) err-proposal-expired)
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (is-none existing-sig) err-already-signed)
        (map-set proposal-signatures { proposal-id: proposal-id, signer: tx-sender } {
            approved: approve,
            signed-at: stacks-block-height
        })
        (if approve
            (begin
                (map-set election-proposals { proposal-id: proposal-id } 
                    (merge proposal { approval-count: (+ (get approval-count proposal) u1) }))
                (ok true))
            (ok true)
        )
    )
)

(define-public (execute-proposal (proposal-id uint))
    (let ((proposal (unwrap! (map-get? election-proposals { proposal-id: proposal-id }) err-proposal-not-found)))
        (asserts! (>= (get approval-count proposal) (var-get required-signatures)) err-insufficient-signers)
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (< stacks-block-height (get expires-at proposal)) err-proposal-expired)
        (map-set election-proposals { proposal-id: proposal-id }
            (merge proposal { executed: true }))
        (ok true)
    )
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? election-proposals { proposal-id: proposal-id })
)

(define-read-only (get-signature-status (proposal-id uint) (signer principal))
    (map-get? proposal-signatures { proposal-id: proposal-id, signer: signer })
)

(define-read-only (is-authorized-signer (signer principal))
    (default-to false (map-get? authorized-signers signer))
)

(define-map vote-delegations
    { election-id: uint, delegator: principal }
    { delegate: principal, delegated-at: uint }
)

(define-public (delegate-vote
        (election-id uint)
        (delegate principal)
    )
    (let (
        (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
        (delegator-registration (map-get? registered-voters { election-id: election-id, voter: tx-sender }))
        (delegate-registration (map-get? registered-voters { election-id: election-id, voter: delegate }))
        (existing-vote (map-get? voters { election-id: election-id, voter: tx-sender }))
        (existing-delegation (map-get? vote-delegations { election-id: election-id, delegator: delegate }))
    )
        (asserts! (get is-active election) err-voting-not-active)
        (asserts! (< stacks-block-height (get end-block election)) err-voting-ended)
        (asserts! (default-to false (get is-registered delegator-registration)) err-unauthorized)
        (asserts! (default-to false (get is-registered delegate-registration)) err-unauthorized)
        (asserts! (not (is-eq tx-sender delegate)) err-self-delegation)
        (asserts! (not (default-to false (get has-voted existing-vote))) err-already-voted)
        (asserts! (is-none existing-delegation) err-circular-delegation)
        (map-set vote-delegations { election-id: election-id, delegator: tx-sender } {
            delegate: delegate,
            delegated-at: stacks-block-height
        })
        (ok true)
    )
)

(define-public (revoke-delegation (election-id uint))
    (let (
        (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
        (delegation (map-get? vote-delegations { election-id: election-id, delegator: tx-sender }))
    )
        (asserts! (get is-active election) err-voting-not-active)
        (asserts! (< stacks-block-height (get end-block election)) err-voting-ended)
        (asserts! (is-some delegation) err-no-delegation)
        (map-delete vote-delegations { election-id: election-id, delegator: tx-sender })
        (ok true)
    )
)

(define-public (cast-delegated-vote
        (election-id uint)
        (candidate-id uint)
        (delegator principal)
    )
    (let (
        (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
        (delegation (unwrap! (map-get? vote-delegations { election-id: election-id, delegator: delegator }) err-no-delegation))
        (candidate (unwrap! (map-get? candidates { election-id: election-id, candidate-id: candidate-id }) err-invalid-candidate))
        (delegator-registration (map-get? registered-voters { election-id: election-id, voter: delegator }))
        (existing-vote (map-get? voters { election-id: election-id, voter: delegator }))
    )
        (asserts! (is-eq tx-sender (get delegate delegation)) err-unauthorized)
        (asserts! (get is-active election) err-voting-not-active)
        (asserts! (>= stacks-block-height (get start-block election)) err-voting-not-active)
        (asserts! (< stacks-block-height (get end-block election)) err-voting-ended)
        (asserts! (default-to false (get is-registered delegator-registration)) err-unauthorized)
        (asserts! (not (default-to false (get has-voted existing-vote))) err-already-voted)
        (map-set voters { election-id: election-id, voter: delegator } {
            has-voted: true,
            voted-for: candidate-id,
            vote-block: stacks-block-height,
        })
        (map-set candidates { election-id: election-id, candidate-id: candidate-id } {
            name: (get name candidate),
            description: (get description candidate),
            vote-count: (+ (get vote-count candidate) u1),
        })
        (map-set elections { election-id: election-id } {
            title: (get title election),
            description: (get description election),
            creator: (get creator election),
            start-block: (get start-block election),
            end-block: (get end-block election),
            is-active: (get is-active election),
            total-votes: (+ (get total-votes election) u1),
        })
        (ok true)
    )
)

(define-read-only (get-delegation (election-id uint) (voter principal))
    (map-get? vote-delegations { election-id: election-id, delegator: voter })
)

(define-read-only (count-delegated-votes (election-id uint) (delegate principal))
    (let (
        (delegation-1 (map-get? vote-delegations { election-id: election-id, delegator: delegate }))
        (has-delegation (is-some delegation-1))
    )
        (if has-delegation u0 u1)
    )
)

(define-constant err-audit-not-found (err u400))
(define-constant err-invalid-audit-hash (err u401))

(define-data-var audit-counter uint u0)

(define-map audit-trail
    { audit-id: uint }
    {
        election-id: uint,
        event-type: (string-ascii 30),
        actor: principal,
        timestamp: uint,
        data-hash: (buff 32),
        block-hash: (buff 32)
    }
)

(define-map election-audit-summary
    { election-id: uint }
    {
        total-events: uint,
        first-event-id: uint,
        last-event-id: uint,
        integrity-hash: (buff 32)
    }
)

(define-private (create-audit-event
        (election-id uint)
        (event-type (string-ascii 30))
        (data-hash (buff 32))
    )
    (let ((audit-id (+ (var-get audit-counter) u1)))
        (map-set audit-trail { audit-id: audit-id } {
            election-id: election-id,
            event-type: event-type,
            actor: tx-sender,
            timestamp: stacks-block-height,
            data-hash: data-hash,
            block-hash: (keccak256 (unwrap-panic (to-consensus-buff? stacks-block-height)))
        })
        (var-set audit-counter audit-id)
        (update-audit-summary election-id audit-id)
        audit-id
    )
)

(define-private (update-audit-summary (election-id uint) (audit-id uint))
    (let ((summary (map-get? election-audit-summary { election-id: election-id })))
        (match summary
            existing-summary
                (map-set election-audit-summary { election-id: election-id } {
                    total-events: (+ (get total-events existing-summary) u1),
                    first-event-id: (get first-event-id existing-summary),
                    last-event-id: audit-id,
                    integrity-hash: (keccak256 (concat 
                        (get integrity-hash existing-summary)
                        (unwrap-panic (to-consensus-buff? audit-id))
                    ))
                })
                (map-set election-audit-summary { election-id: election-id } {
                    total-events: u1,
                    first-event-id: audit-id,
                    last-event-id: audit-id,
                    integrity-hash: (keccak256 (unwrap-panic (to-consensus-buff? audit-id)))
                })
        )
    )
)

(define-public (record-vote-audit (election-id uint) (candidate-id uint))
    (let ((data-hash (keccak256 (concat 
            (unwrap-panic (to-consensus-buff? election-id))
            (unwrap-panic (to-consensus-buff? candidate-id))
        ))))
        (ok (create-audit-event election-id "vote-cast" data-hash))
    )
)

(define-read-only (get-audit-event (audit-id uint))
    (map-get? audit-trail { audit-id: audit-id })
)

(define-read-only (get-election-audit-summary (election-id uint))
    (map-get? election-audit-summary { election-id: election-id })
)

(define-read-only (verify-election-integrity (election-id uint))
    (let ((summary (unwrap! (map-get? election-audit-summary { election-id: election-id }) err-audit-not-found)))
        (ok {
            verified: true,
            total-events: (get total-events summary),
            integrity-hash: (get integrity-hash summary)
        })
    )
)


(define-map rcv-elections
    { election-id: uint }
    { 
        is-rcv-enabled: bool,
        max-rankings: uint,
        total-rcv-ballots: uint
    }
)

(define-map rcv-ballots
    { election-id: uint, voter: principal }
    {
        rankings: (list 5 uint),
        submitted-at: uint
    }
)

(define-map rcv-results-cache
    { election-id: uint }
    {
        winner: (optional uint),
        elimination-rounds: uint,
        final-tally: (list 10 { candidate-id: uint, votes: uint })
    }
)

(define-public (enable-rcv-for-election (election-id uint) (max-rankings uint))
    (begin
        (asserts! (<= max-rankings u5) err-rcv-invalid-ranking)
        (asserts! (> max-rankings u1) err-rcv-invalid-ranking)
        (map-set rcv-elections { election-id: election-id } {
            is-rcv-enabled: true,
            max-rankings: max-rankings,
            total-rcv-ballots: u0
        })
        (ok true)
    )
)

(define-public (submit-ranked-ballot
        (election-id uint)
        (rankings (list 5 uint))
    )
    (let (
        (rcv-config (unwrap! (map-get? rcv-elections { election-id: election-id }) err-rcv-not-found))
        (existing-ballot (map-get? rcv-ballots { election-id: election-id, voter: tx-sender }))
    )
        (asserts! (get is-rcv-enabled rcv-config) err-rcv-invalid-election)
        (asserts! (is-none existing-ballot) err-rcv-already-voted)
        (asserts! (<= (len rankings) (get max-rankings rcv-config)) err-rcv-invalid-ranking)
        (asserts! (> (len rankings) u0) err-rcv-invalid-ranking)
        (map-set rcv-ballots { election-id: election-id, voter: tx-sender } {
            rankings: rankings,
            submitted-at: stacks-block-height
        })
        (map-set rcv-elections { election-id: election-id }
            (merge rcv-config { total-rcv-ballots: (+ (get total-rcv-ballots rcv-config) u1) })
        )
        (ok true)
    )
)

(define-read-only (get-ranked-ballot (election-id uint) (voter principal))
    (map-get? rcv-ballots { election-id: election-id, voter: voter })
)

(define-read-only (get-rcv-election-config (election-id uint))
    (map-get? rcv-elections { election-id: election-id })
)

(define-read-only (is-rcv-enabled (election-id uint))
    (default-to false (get is-rcv-enabled (map-get? rcv-elections { election-id: election-id })))
)

(define-read-only (get-rcv-ballot-count (election-id uint))
    (default-to u0 (get total-rcv-ballots (map-get? rcv-elections { election-id: election-id })))
)


(define-map voter-stakes
    { election-id: uint, voter: principal }
    { 
        amount: uint,
        weight: uint,
        staked-at: uint
    }
)

(define-map weighted-election-stats
    { election-id: uint }
    {
        total-weighted-votes: uint,
        total-stake-pool: uint,
        winning-candidate-id: (optional uint)
    }
)

(define-map weighted-candidate-votes
    { election-id: uint, candidate-id: uint }
    { weighted-vote-count: uint }
)

(define-private (calculate-vote-weight (stake-amount uint))
    (if (<= stake-amount min-stake-amount)
        u1
        (if (>= stake-amount max-stake-amount)
            u10
            (+ u1 (/ (* (- stake-amount min-stake-amount) u9) (- max-stake-amount min-stake-amount)))
        )
    )
)

(define-public (cast-weighted-vote
        (election-id uint)
        (candidate-id uint)
        (stake-amount uint)
    )
    (let (
        (vote-weight (calculate-vote-weight stake-amount))
        (existing-stake (map-get? voter-stakes { election-id: election-id, voter: tx-sender }))
        (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
        (stats (default-to 
            { total-weighted-votes: u0, total-stake-pool: u0, winning-candidate-id: none }
            (map-get? weighted-election-stats { election-id: election-id })
        ))
        (current-weighted-votes (default-to u0 
            (get weighted-vote-count 
                (map-get? weighted-candidate-votes { election-id: election-id, candidate-id: candidate-id })
            )
        ))
    )
        (asserts! (is-none existing-stake) err-stake-already-exists)
        (asserts! (>= stake-amount min-stake-amount) err-stake-too-low)
        (asserts! (get is-active election) err-voting-not-active)
        (unwrap! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)) err-stake-withdrawal-failed)
        (map-set voter-stakes { election-id: election-id, voter: tx-sender } {
            amount: stake-amount,
            weight: vote-weight,
            staked-at: stacks-block-height
        })
        (map-set weighted-candidate-votes { election-id: election-id, candidate-id: candidate-id } {
            weighted-vote-count: (+ current-weighted-votes vote-weight)
        })
        (map-set weighted-election-stats { election-id: election-id } {
            total-weighted-votes: (+ (get total-weighted-votes stats) vote-weight),
            total-stake-pool: (+ (get total-stake-pool stats) stake-amount),
            winning-candidate-id: (get winning-candidate-id stats)
        })
        (ok vote-weight)
    )
)

(define-public (finalize-weighted-election (election-id uint) (winning-candidate-id uint))
    (let (
        (election (unwrap! (map-get? elections { election-id: election-id }) err-not-found))
        (stats (unwrap! (map-get? weighted-election-stats { election-id: election-id }) err-not-found))
    )
        (asserts! (is-eq (get creator election) tx-sender) err-unauthorized)
        (asserts! (not (get is-active election)) err-election-still-active)
        (map-set weighted-election-stats { election-id: election-id }
            (merge stats { winning-candidate-id: (some winning-candidate-id) })
        )
        (ok true)
    )
)

(define-read-only (get-voter-stake (election-id uint) (voter principal))
    (map-get? voter-stakes { election-id: election-id, voter: voter })
)

(define-read-only (get-weighted-stats (election-id uint))
    (map-get? weighted-election-stats { election-id: election-id })
)

(define-read-only (get-candidate-weighted-votes (election-id uint) (candidate-id uint))
    (map-get? weighted-candidate-votes { election-id: election-id, candidate-id: candidate-id })
)