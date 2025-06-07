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
