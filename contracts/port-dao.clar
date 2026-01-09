;; Smart Port Operations DAO - PortDAO
;; A decentralized system for managing port operations with transparency

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-dock-occupied (err u107))
(define-constant err-vessel-not-docked (err u108))
(define-constant err-worker-busy (err u109))
(define-constant err-proposal-closed (err u110))
(define-constant err-already-voted (err u111))
(define-constant err-invalid-proposal (err u112))

;; Cargo status constants
(define-constant status-registered u1)
(define-constant status-in-transit u2)
(define-constant status-arrived u3)
(define-constant status-inspected u4)
(define-constant status-cleared u5)
(define-constant status-delivered u6)

;; Data Variables
(define-data-var cargo-counter uint u0)
(define-data-var vessel-counter uint u0)
(define-data-var worker-counter uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var dock-counter uint u10)
(define-data-var base-cargo-fee uint u1000)
(define-data-var port-revenue uint u0)
(define-data-var total-cargo-processed uint u0)

;; Data Maps

;; Cargo tracking
(define-map cargos
  { cargo-id: uint }
  {
    owner: principal,
    weight: uint,
    status: uint,
    vessel-id: uint,
    handling-fee: uint,
    registered-at: uint,
    delivered-at: uint,
    description: (string-ascii 100)
  }
)

;; Vessel management
(define-map vessels
  { vessel-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    capacity: uint,
    dock-number: uint,
    cargo-count: uint,
    is-docked: bool,
    arrival-time: uint,
    departure-time: uint
  }
)

;; Port worker system
(define-map port-workers
  { worker-id: uint }
  {
    worker: principal,
    name: (string-ascii 50),
    reputation-score: uint,
    tasks-completed: uint,
    tasks-assigned: uint,
    is-active: bool,
    registered-at: uint
  }
)

;; Worker assignments
(define-map worker-assignments
  { assignment-id: uint }
  {
    worker-id: uint,
    cargo-id: uint,
    assigned-at: uint,
    completed-at: uint,
    is-completed: bool
  }
)

;; Dock management
(define-map docks
  { dock-number: uint }
  {
    is-occupied: bool,
    vessel-id: uint,
    capacity: uint
  }
)

;; DAO Governance proposals
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    end-block: uint,
    is-executed: bool,
    is-active: bool,
    proposed-fee: uint
  }
)

;; Voting records
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool }
)

;; Worker lookup by principal
(define-map worker-lookup
  { worker: principal }
  { worker-id: uint }
)

;; Vessel lookup by principal
(define-map vessel-lookup
  { owner: principal }
  { vessel-id: uint }
)

;; Assignment counter
(define-data-var assignment-counter uint u0)

;; Read-only functions

(define-read-only (get-cargo (cargo-id uint))
  (map-get? cargos { cargo-id: cargo-id })
)

(define-read-only (get-vessel (vessel-id uint))
  (map-get? vessels { vessel-id: vessel-id })
)

(define-read-only (get-port-worker (worker-id uint))
  (map-get? port-workers { worker-id: worker-id })
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-dock (dock-number uint))
  (map-get? docks { dock-number: dock-number })
)

(define-read-only (get-assignment (assignment-id uint))
  (map-get? worker-assignments { assignment-id: assignment-id })
)

(define-read-only (get-base-cargo-fee)
  (ok (var-get base-cargo-fee))
)

(define-read-only (get-port-revenue)
  (ok (var-get port-revenue))
)

(define-read-only (get-total-cargo-processed)
  (ok (var-get total-cargo-processed))
)

(define-read-only (calculate-cargo-fee (weight uint))
  (let
    (
      (base-fee (var-get base-cargo-fee))
      (weight-fee (/ (* weight base-fee) u10000))
    )
    (ok (+ base-fee weight-fee))
  )
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-worker-by-principal (worker principal))
  (match (map-get? worker-lookup { worker: worker })
    worker-data (map-get? port-workers { worker-id: (get worker-id worker-data) })
    none
  )
)

;; Public functions

;; Cargo management
(define-public (register-cargo (weight uint) (description (string-ascii 100)))
  (let
    (
      (cargo-id (+ (var-get cargo-counter) u1))
      (fee (unwrap! (calculate-cargo-fee weight) err-invalid-amount))
      (current-height stacks-block-height)
    )
    (asserts! (> weight u0) err-invalid-amount)
    (try! (stx-transfer? fee tx-sender (as-contract tx-sender)))
    (map-set cargos
      { cargo-id: cargo-id }
      {
        owner: tx-sender,
        weight: weight,
        status: status-registered,
        vessel-id: u0,
        handling-fee: fee,
        registered-at: current-height,
        delivered-at: u0,
        description: description
      }
    )
    (var-set cargo-counter cargo-id)
    (var-set port-revenue (+ (var-get port-revenue) fee))
    (ok cargo-id)
  )
)

(define-public (update-cargo-status (cargo-id uint) (new-status uint))
  (let
    (
      (cargo (unwrap! (get-cargo cargo-id) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (or (is-eq tx-sender (get owner cargo)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (and (>= new-status status-registered) (<= new-status status-delivered)) err-invalid-status)
    (map-set cargos
      { cargo-id: cargo-id }
      (merge cargo { 
        status: new-status,
        delivered-at: (if (is-eq new-status status-delivered) current-height (get delivered-at cargo))
      })
    )
    (if (is-eq new-status status-delivered)
      (var-set total-cargo-processed (+ (var-get total-cargo-processed) u1))
      true
    )
    (ok true)
  )
)

(define-public (assign-cargo-to-vessel (cargo-id uint) (vessel-id uint))
  (let
    (
      (cargo (unwrap! (get-cargo cargo-id) err-not-found))
      (vessel (unwrap! (get-vessel vessel-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner cargo)) err-unauthorized)
    (asserts! (get is-docked vessel) err-vessel-not-docked)
    (asserts! (< (get cargo-count vessel) (get capacity vessel)) err-invalid-amount)
    (map-set cargos
      { cargo-id: cargo-id }
      (merge cargo { vessel-id: vessel-id, status: status-in-transit })
    )
    (map-set vessels
      { vessel-id: vessel-id }
      (merge vessel { cargo-count: (+ (get cargo-count vessel) u1) })
    )
    (ok true)
  )
)

;; Vessel management
(define-public (register-vessel (capacity uint) (name (string-ascii 50)))
  (let
    (
      (vessel-id (+ (var-get vessel-counter) u1))
    )
    (asserts! (> capacity u0) err-invalid-amount)
    (map-set vessels
      { vessel-id: vessel-id }
      {
        owner: tx-sender,
        name: name,
        capacity: capacity,
        dock-number: u0,
        cargo-count: u0,
        is-docked: false,
        arrival-time: u0,
        departure-time: u0
      }
    )
    (map-set vessel-lookup { owner: tx-sender } { vessel-id: vessel-id })
    (var-set vessel-counter vessel-id)
    (ok vessel-id)
  )
)

(define-public (dock-vessel (vessel-id uint) (dock-number uint))
  (let
    (
      (vessel (unwrap! (get-vessel vessel-id) err-not-found))
      (dock (unwrap! (get-dock dock-number) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get owner vessel)) err-unauthorized)
    (asserts! (not (get is-occupied dock)) err-dock-occupied)
    (asserts! (not (get is-docked vessel)) err-already-exists)
    (map-set vessels
      { vessel-id: vessel-id }
      (merge vessel { 
        is-docked: true, 
        dock-number: dock-number,
        arrival-time: current-height
      })
    )
    (map-set docks
      { dock-number: dock-number }
      (merge dock { is-occupied: true, vessel-id: vessel-id })
    )
    (ok true)
  )
)

(define-public (undock-vessel (vessel-id uint))
  (let
    (
      (vessel (unwrap! (get-vessel vessel-id) err-not-found))
      (dock-number (get dock-number vessel))
      (dock (unwrap! (get-dock dock-number) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get owner vessel)) err-unauthorized)
    (asserts! (get is-docked vessel) err-vessel-not-docked)
    (map-set vessels
      { vessel-id: vessel-id }
      (merge vessel { 
        is-docked: false,
        departure-time: current-height,
        dock-number: u0
      })
    )
    (map-set docks
      { dock-number: dock-number }
      (merge dock { is-occupied: false, vessel-id: u0 })
    )
    (ok true)
  )
)

;; Port worker management
(define-public (register-port-worker (name (string-ascii 50)))
  (let
    (
      (worker-id (+ (var-get worker-counter) u1))
      (current-height stacks-block-height)
    )
    (asserts! (is-none (map-get? worker-lookup { worker: tx-sender })) err-already-exists)
    (map-set port-workers
      { worker-id: worker-id }
      {
        worker: tx-sender,
        name: name,
        reputation-score: u100,
        tasks-completed: u0,
        tasks-assigned: u0,
        is-active: true,
        registered-at: current-height
      }
    )
    (map-set worker-lookup { worker: tx-sender } { worker-id: worker-id })
    (var-set worker-counter worker-id)
    (ok worker-id)
  )
)

(define-public (assign-task-to-worker (worker-id uint) (cargo-id uint))
  (let
    (
      (worker (unwrap! (get-port-worker worker-id) err-not-found))
      (cargo (unwrap! (get-cargo cargo-id) err-not-found))
      (assignment-id (+ (var-get assignment-counter) u1))
      (current-height stacks-block-height)
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get owner cargo))) err-unauthorized)
    (asserts! (get is-active worker) err-worker-busy)
    (map-set worker-assignments
      { assignment-id: assignment-id }
      {
        worker-id: worker-id,
        cargo-id: cargo-id,
        assigned-at: current-height,
        completed-at: u0,
        is-completed: false
      }
    )
    (map-set port-workers
      { worker-id: worker-id }
      (merge worker { tasks-assigned: (+ (get tasks-assigned worker) u1) })
    )
    (var-set assignment-counter assignment-id)
    (ok assignment-id)
  )
)

(define-public (complete-task (assignment-id uint))
  (let
    (
      (assignment (unwrap! (get-assignment assignment-id) err-not-found))
      (worker-data (unwrap! (map-get? worker-lookup { worker: tx-sender }) err-unauthorized))
      (worker (unwrap! (get-port-worker (get worker-id worker-data)) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (get worker-id assignment) (get worker-id worker-data)) err-unauthorized)
    (asserts! (not (get is-completed assignment)) err-already-exists)
    (map-set worker-assignments
      { assignment-id: assignment-id }
      (merge assignment { 
        is-completed: true,
        completed-at: current-height
      })
    )
    (map-set port-workers
      { worker-id: (get worker-id worker-data) }
      (merge worker { 
        tasks-completed: (+ (get tasks-completed worker) u1),
        reputation-score: (+ (get reputation-score worker) u10)
      })
    )
    (ok true)
  )
)

;; DAO Governance
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (proposed-fee uint))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (current-height stacks-block-height)
    )
    (map-set proposals
      { proposal-id: proposal-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        votes-for: u0,
        votes-against: u0,
        end-block: (+ current-height u1440),
        is-executed: false,
        is-active: true,
        proposed-fee: proposed-fee
      }
    )
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (get is-active proposal) err-proposal-closed)
    (asserts! (< current-height (get end-block proposal)) err-proposal-closed)
    (asserts! (not (has-voted proposal-id tx-sender)) err-already-voted)
    (map-set votes { proposal-id: proposal-id, voter: tx-sender } { vote: vote-for })
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if vote-for (+ (get votes-for proposal) u1) (get votes-for proposal)),
        votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) u1))
      })
    )
    (ok true)
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get is-active proposal) err-proposal-closed)
    (asserts! (>= current-height (get end-block proposal)) err-invalid-proposal)
    (asserts! (not (get is-executed proposal)) err-already-exists)
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) err-invalid-proposal)
    (var-set base-cargo-fee (get proposed-fee proposal))
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { is-executed: true, is-active: false })
    )
    (ok true)
  )
)

;; Initialize docks
(define-public (initialize-docks)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set docks { dock-number: u1 } { is-occupied: false, vessel-id: u0, capacity: u50000 })
    (map-set docks { dock-number: u2 } { is-occupied: false, vessel-id: u0, capacity: u50000 })
    (map-set docks { dock-number: u3 } { is-occupied: false, vessel-id: u0, capacity: u50000 })
    (map-set docks { dock-number: u4 } { is-occupied: false, vessel-id: u0, capacity: u50000 })
    (map-set docks { dock-number: u5 } { is-occupied: false, vessel-id: u0, capacity: u50000 })
    (map-set docks { dock-number: u6 } { is-occupied: false, vessel-id: u0, capacity: u30000 })
    (map-set docks { dock-number: u7 } { is-occupied: false, vessel-id: u0, capacity: u30000 })
    (map-set docks { dock-number: u8 } { is-occupied: false, vessel-id: u0, capacity: u30000 })
    (map-set docks { dock-number: u9 } { is-occupied: false, vessel-id: u0, capacity: u20000 })
    (map-set docks { dock-number: u10 } { is-occupied: false, vessel-id: u0, capacity: u20000 })
    (ok true)
  )
)

;; Administrative functions
(define-public (update-base-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-fee u0) err-invalid-amount)
    (var-set base-cargo-fee new-fee)
    (ok true)
  )
)

(define-public (deactivate-worker (worker-id uint))
  (let
    (
      (worker (unwrap! (get-port-worker worker-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set port-workers
      { worker-id: worker-id }
      (merge worker { is-active: false })
    )
    (ok true)
  )
)

(define-public (activate-worker (worker-id uint))
  (let
    (
      (worker (unwrap! (get-port-worker worker-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set port-workers
      { worker-id: worker-id }
      (merge worker { is-active: true })
    )
    (ok true)
  )
)

;; title: port-dao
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

