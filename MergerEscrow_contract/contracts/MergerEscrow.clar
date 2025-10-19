;; title: MergerEscrow
;; version: 1.0.0
;; summary: Multi-signature wallet for M&A transaction funds
;; description: A smart contract managing merger and acquisition transaction funds
;;              requiring approval from buyer, seller, and legal counsel before
;;              releasing funds. Supports multiple escrow transactions with individual
;;              approval workflows.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-escrow-not-found (err u102))
(define-constant err-escrow-already-exists (err u103))
(define-constant err-already-approved (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-escrow-not-funded (err u106))
(define-constant err-escrow-already-released (err u107))
(define-constant err-escrow-already-refunded (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-invalid-participant (err u110))

;; Escrow states
(define-constant state-created u0)
(define-constant state-funded u1)
(define-constant state-released u2)
(define-constant state-refunded u3)

;; data vars
;;
(define-data-var escrow-nonce uint u0)

;; data maps
;;

;; Escrow structure containing all transaction details
(define-map escrows
    uint
    {
        buyer: principal,
        seller: principal,
        legal-counsel: principal,
        amount: uint,
        state: uint,
        buyer-approved: bool,
        seller-approved: bool,
        counsel-approved: bool,
        created-at: uint,
        description: (string-ascii 256)
    }
)

;; Track escrows by participant for easy lookup
(define-map participant-escrows
    { participant: principal, escrow-id: uint }
    bool
)

;; public functions
;;

;; Create a new escrow with specified participants and amount
;; @param buyer: The buyer's principal address
;; @param seller: The seller's principal address
;; @param legal-counsel: The legal counsel's principal address
;; @param amount: The amount of STX to be held in escrow
;; @param description: A description of the transaction
;; @returns: The escrow ID on success
(define-public (create-escrow
    (buyer principal)
    (seller principal)
    (legal-counsel principal)
    (amount uint)
    (description (string-ascii 256)))
    (let
        (
            (escrow-id (var-get escrow-nonce))
        )
        ;; Validate inputs
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (is-distinct buyer seller legal-counsel) err-invalid-participant)

        ;; Create the escrow
        (map-set escrows escrow-id {
            buyer: buyer,
            seller: seller,
            legal-counsel: legal-counsel,
            amount: amount,
            state: state-created,
            buyer-approved: false,
            seller-approved: false,
            counsel-approved: false,
            created-at: stacks-block-height,
            description: description
        })

        ;; Track participants
        (map-set participant-escrows { participant: buyer, escrow-id: escrow-id } true)
        (map-set participant-escrows { participant: seller, escrow-id: escrow-id } true)
        (map-set participant-escrows { participant: legal-counsel, escrow-id: escrow-id } true)

        ;; Increment nonce
        (var-set escrow-nonce (+ escrow-id u1))

        (ok escrow-id)
    )
)

;; Fund an existing escrow (buyer deposits funds)
;; @param escrow-id: The ID of the escrow to fund
;; @returns: Success boolean
(define-public (fund-escrow (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        ;; Verify caller is the buyer
        (asserts! (is-eq tx-sender (get buyer escrow)) err-not-authorized)

        ;; Verify escrow is in created state
        (asserts! (is-eq (get state escrow) state-created) err-escrow-already-released)

        ;; Transfer funds from buyer to contract
        (try! (stx-transfer? (get amount escrow) tx-sender (as-contract tx-sender)))

        ;; Update escrow state
        (map-set escrows escrow-id (merge escrow { state: state-funded }))

        (ok true)
    )
)

;; Approve the escrow release as buyer
;; @param escrow-id: The ID of the escrow to approve
;; @returns: Success boolean
(define-public (approve-as-buyer (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        ;; Verify caller is the buyer
        (asserts! (is-eq tx-sender (get buyer escrow)) err-not-authorized)

        ;; Verify escrow is funded
        (asserts! (is-eq (get state escrow) state-funded) err-escrow-not-funded)

        ;; Verify not already approved
        (asserts! (not (get buyer-approved escrow)) err-already-approved)

        ;; Update approval
        (map-set escrows escrow-id (merge escrow { buyer-approved: true }))

        ;; Check if all approvals are complete and release funds
        (try! (check-and-release escrow-id))

        (ok true)
    )
)

;; Approve the escrow release as seller
;; @param escrow-id: The ID of the escrow to approve
;; @returns: Success boolean
(define-public (approve-as-seller (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        ;; Verify caller is the seller
        (asserts! (is-eq tx-sender (get seller escrow)) err-not-authorized)

        ;; Verify escrow is funded
        (asserts! (is-eq (get state escrow) state-funded) err-escrow-not-funded)

        ;; Verify not already approved
        (asserts! (not (get seller-approved escrow)) err-already-approved)

        ;; Update approval
        (map-set escrows escrow-id (merge escrow { seller-approved: true }))

        ;; Check if all approvals are complete and release funds
        (try! (check-and-release escrow-id))

        (ok true)
    )
)

;; Approve the escrow release as legal counsel
;; @param escrow-id: The ID of the escrow to approve
;; @returns: Success boolean
(define-public (approve-as-counsel (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        ;; Verify caller is the legal counsel
        (asserts! (is-eq tx-sender (get legal-counsel escrow)) err-not-authorized)

        ;; Verify escrow is funded
        (asserts! (is-eq (get state escrow) state-funded) err-escrow-not-funded)

        ;; Verify not already approved
        (asserts! (not (get counsel-approved escrow)) err-already-approved)

        ;; Update approval
        (map-set escrows escrow-id (merge escrow { counsel-approved: true }))

        ;; Check if all approvals are complete and release funds
        (try! (check-and-release escrow-id))

        (ok true)
    )
)

;; Refund the escrow to the buyer (requires all three parties to approve)
;; This can be used if the deal falls through
;; @param escrow-id: The ID of the escrow to refund
;; @returns: Success boolean
(define-public (refund-escrow (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        ;; Verify escrow is funded
        (asserts! (is-eq (get state escrow) state-funded) err-escrow-not-funded)

        ;; Verify all parties have approved (using the approval flags as consent for refund)
        (asserts! (and
            (get buyer-approved escrow)
            (get seller-approved escrow)
            (get counsel-approved escrow))
            err-not-authorized)

        ;; Transfer funds back to buyer
        (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get buyer escrow))))

        ;; Update state
        (map-set escrows escrow-id (merge escrow { state: state-refunded }))

        (ok true)
    )
)

;; Revoke approval (allows a party to withdraw their approval before release)
;; @param escrow-id: The ID of the escrow
;; @returns: Success boolean
(define-public (revoke-approval (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        ;; Verify escrow is still funded (not released or refunded)
        (asserts! (is-eq (get state escrow) state-funded) err-escrow-already-released)

        ;; Check which party is revoking and update accordingly
        (if (is-eq tx-sender (get buyer escrow))
            (map-set escrows escrow-id (merge escrow { buyer-approved: false }))
            (if (is-eq tx-sender (get seller escrow))
                (map-set escrows escrow-id (merge escrow { seller-approved: false }))
                (if (is-eq tx-sender (get legal-counsel escrow))
                    (map-set escrows escrow-id (merge escrow { counsel-approved: false }))
                    (asserts! false err-not-authorized)
                )
            )
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get escrow details by ID
;; @param escrow-id: The ID of the escrow
;; @returns: Escrow data or none
(define-read-only (get-escrow (escrow-id uint))
    (map-get? escrows escrow-id)
)

;; Check if an address is a participant in an escrow
;; @param participant: The principal to check
;; @param escrow-id: The escrow ID to check
;; @returns: True if participant, false otherwise
(define-read-only (is-participant (participant principal) (escrow-id uint))
    (default-to false (map-get? participant-escrows { participant: participant, escrow-id: escrow-id }))
)

;; Get the current escrow nonce (next escrow ID)
;; @returns: The current nonce value
(define-read-only (get-escrow-nonce)
    (var-get escrow-nonce)
)

;; Check if all approvals are complete
;; @param escrow-id: The ID of the escrow
;; @returns: True if all approved, false otherwise
(define-read-only (all-approved (escrow-id uint))
    (match (map-get? escrows escrow-id)
        escrow (and
            (get buyer-approved escrow)
            (get seller-approved escrow)
            (get counsel-approved escrow))
        false
    )
)

;; Get approval status for an escrow
;; @param escrow-id: The ID of the escrow
;; @returns: Tuple with approval status for each party
(define-read-only (get-approval-status (escrow-id uint))
    (match (map-get? escrows escrow-id)
        escrow (ok {
            buyer-approved: (get buyer-approved escrow),
            seller-approved: (get seller-approved escrow),
            counsel-approved: (get counsel-approved escrow),
            all-approved: (and
                (get buyer-approved escrow)
                (get seller-approved escrow)
                (get counsel-approved escrow))
        })
        err-escrow-not-found
    )
)

;; private functions
;;

;; Internal function to check if all approvals are complete and release funds
;; @param escrow-id: The ID of the escrow
;; @returns: Success boolean
(define-private (check-and-release (escrow-id uint))
    (let
        (
            (escrow (unwrap! (map-get? escrows escrow-id) err-escrow-not-found))
        )
        ;; Check if all three parties have approved
        (if (and
                (get buyer-approved escrow)
                (get seller-approved escrow)
                (get counsel-approved escrow))
            (begin
                ;; Transfer funds to seller
                (try! (as-contract (stx-transfer? (get amount escrow) tx-sender (get seller escrow))))

                ;; Update state to released
                (map-set escrows escrow-id (merge escrow { state: state-released }))

                (ok true)
            )
            (ok false)
        )
    )
)

;; Helper function to check if three values are distinct
;; @param a: First principal
;; @param b: Second principal
;; @param c: Third principal
;; @returns: True if all are different
(define-private (is-distinct (a principal) (b principal) (c principal))
    (and
        (not (is-eq a b))
        (not (is-eq a c))
        (not (is-eq b c))
    )
)
