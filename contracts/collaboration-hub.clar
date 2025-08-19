;; Collaboration Hub Contract
;; Facilitates multi-author collaboration and contribution tracking

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-PROJECT-NOT-FOUND (err u401))
(define-constant ERR-CONTRIBUTOR-NOT-FOUND (err u402))
(define-constant ERR-INVALID-PERCENTAGE (err u403))
(define-constant ERR-PROJECT-FINALIZED (err u404))
(define-constant ERR-INVALID-INPUT (err u405))
(define-constant ERR-ALREADY-EXISTS (err u406))
(define-constant ERR-INSUFFICIENT-CONTRIBUTIONS (err u407))

;; Project status constants
(define-constant STATUS-ACTIVE "active")
(define-constant STATUS-REVIEW "review")
(define-constant STATUS-FINALIZED "finalized")
(define-constant STATUS-PUBLISHED "published")

;; Contribution type constants
(define-constant CONTRIB-WRITING "writing")
(define-constant CONTRIB-EDITING "editing")
(define-constant CONTRIB-RESEARCH "research")
(define-constant CONTRIB-REVIEW "review")
(define-constant CONTRIB-CONCEPT "concept")

;; Data Variables
(define-data-var next-project-id uint u1)
(define-data-var next-contribution-id uint u1)

;; Data Maps
(define-map collaborative-projects
  { project-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    lead-author: principal,
    status: (string-ascii 20),
    creation-date: uint,
    deadline: (optional uint),
    finalization-date: (optional uint),
    total-contributors: uint,
    manuscript-id: (optional uint),
    genre: (string-ascii 50)
  }
)

(define-map project-contributors
  { project-id: uint, contributor: principal }
  {
    role: (string-ascii 20),
    contribution-percentage: uint,
    join-date: uint,
    active: bool,
    total-contributions: uint,
    last-activity: uint
  }
)

(define-map contribution-records
  { contribution-id: uint }
  {
    project-id: uint,
    contributor: principal,
    contribution-type: (string-ascii 20),
    description: (string-ascii 200),
    word-count: uint,
    timestamp: uint,
    verified: bool,
    verified-by: (optional principal)
  }
)

(define-map project-permissions
  { project-id: uint, contributor: principal }
  {
    can-edit: bool,
    can-review: bool,
    can-invite: bool,
    can-finalize: bool
  }
)

(define-map collaboration-invitations
  { project-id: uint, invitee: principal }
  {
    invited-by: principal,
    invitation-date: uint,
    role: (string-ascii 20),
    message: (string-ascii 200),
    status: (string-ascii 20) ;; "pending", "accepted", "declined"
  }
)

(define-map project-milestones
  { project-id: uint, milestone-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 300),
    target-date: uint,
    completed: bool,
    completed-by: (optional principal),
    completion-date: (optional uint)
  }
)

(define-map contributor-stats
  { contributor: principal }
  {
    total-projects: uint,
    active-projects: uint,
    completed-projects: uint,
    total-contributions: uint,
    reputation-score: uint
  }
)

;; Project Management Functions
(define-public (create-collaboration-project
  (title (string-ascii 100))
  (description (string-ascii 500))
  (deadline (optional uint))
  (genre (string-ascii 50)))
  (let
    (
      (project-id (var-get next-project-id))
    )
    (begin
      ;; Validate inputs
      (asserts! (> (len title) u0) ERR-INVALID-INPUT)
      (asserts! (> (len description) u0) ERR-INVALID-INPUT)

      ;; Create project
      (map-set collaborative-projects
        { project-id: project-id }
        {
          title: title,
          description: description,
          lead-author: tx-sender,
          status: STATUS-ACTIVE,
          creation-date: block-height,
          deadline: deadline,
          finalization-date: none,
          total-contributors: u1,
          manuscript-id: none,
          genre: genre
        }
      )

      ;; Add lead author as contributor
      (map-set project-contributors
        { project-id: project-id, contributor: tx-sender }
        {
          role: "lead-author",
          contribution-percentage: u0, ;; Will be calculated later
          join-date: block-height,
          active: true,
          total-contributions: u0,
          last-activity: block-height
        }
      )

      ;; Set lead author permissions
      (map-set project-permissions
        { project-id: project-id, contributor: tx-sender }
        {
          can-edit: true,
          can-review: true,
          can-invite: true,
          can-finalize: true
        }
      )

      ;; Update contributor stats
      (update-contributor-stats tx-sender u1 u1 u0)

      ;; Increment project ID
      (var-set next-project-id (+ project-id u1))

      (ok project-id)
    )
  )
)

(define-public (invite-contributor
  (project-id uint)
  (invitee principal)
  (role (string-ascii 20))
  (message (string-ascii 200)))
  (let
    (
      (project (unwrap! (map-get? collaborative-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
      (permissions (unwrap! (map-get? project-permissions { project-id: project-id, contributor: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    (begin
      ;; Check if project is active
      (asserts! (is-eq (get status project) STATUS-ACTIVE) ERR-PROJECT-FINALIZED)

      ;; Check invitation permissions
      (asserts! (get can-invite permissions) ERR-NOT-AUTHORIZED)

      ;; Check if invitation already exists
      (asserts! (is-none (map-get? collaboration-invitations { project-id: project-id, invitee: invitee })) ERR-ALREADY-EXISTS)

      ;; Create invitation
      (map-set collaboration-invitations
        { project-id: project-id, invitee: invitee }
        {
          invited-by: tx-sender,
          invitation-date: block-height,
          role: role,
          message: message,
          status: "pending"
        }
      )

      (ok true)
    )
  )
)

(define-public (accept-invitation (project-id uint))
  (let
    (
      (invitation (unwrap! (map-get? collaboration-invitations { project-id: project-id, invitee: tx-sender }) ERR-NOT-AUTHORIZED))
      (project (unwrap! (map-get? collaborative-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    )
    (begin
      ;; Check invitation status
      (asserts! (is-eq (get status invitation) "pending") ERR-NOT-AUTHORIZED)

      ;; Check if project is still active
      (asserts! (is-eq (get status project) STATUS-ACTIVE) ERR-PROJECT-FINALIZED)

      ;; Update invitation status
      (map-set collaboration-invitations
        { project-id: project-id, invitee: tx-sender }
        (merge invitation { status: "accepted" })
      )

      ;; Add contributor to project
      (map-set project-contributors
        { project-id: project-id, contributor: tx-sender }
        {
          role: (get role invitation),
          contribution-percentage: u0,
          join-date: block-height,
          active: true,
          total-contributions: u0,
          last-activity: block-height
        }
      )

      ;; Set default permissions based on role
      (map-set project-permissions
        { project-id: project-id, contributor: tx-sender }
        (get-default-permissions (get role invitation))
      )

      ;; Update project contributor count
      (map-set collaborative-projects
        { project-id: project-id }
        (merge project { total-contributors: (+ (get total-contributors project) u1) })
      )

      ;; Update contributor stats
      (update-contributor-stats tx-sender u1 u1 u0)

      (ok true)
    )
  )
)

;; Contribution Tracking Functions
(define-public (record-contribution
  (project-id uint)
  (contribution-type (string-ascii 20))
  (description (string-ascii 200))
  (word-count uint))
  (let
    (
      (project (unwrap! (map-get? collaborative-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
      (contributor-info (unwrap! (map-get? project-contributors { project-id: project-id, contributor: tx-sender }) ERR-CONTRIBUTOR-NOT-FOUND))
      (contribution-id (var-get next-contribution-id))
    )
    (begin
      ;; Check if project is active
      (asserts! (is-eq (get status project) STATUS-ACTIVE) ERR-PROJECT-FINALIZED)

      ;; Check if contributor is active
      (asserts! (get active contributor-info) ERR-NOT-AUTHORIZED)

      ;; Validate inputs
      (asserts! (> (len description) u0) ERR-INVALID-INPUT)

      ;; Record contribution
      (map-set contribution-records
        { contribution-id: contribution-id }
        {
          project-id: project-id,
          contributor: tx-sender,
          contribution-type: contribution-type,
          description: description,
          word-count: word-count,
          timestamp: block-height,
          verified: false,
          verified-by: none
        }
      )

      ;; Update contributor info
      (map-set project-contributors
        { project-id: project-id, contributor: tx-sender }
        (merge contributor-info {
          total-contributions: (+ (get total-contributions contributor-info) u1),
          last-activity: block-height
        })
      )

      ;; Increment contribution ID
      (var-set next-contribution-id (+ contribution-id u1))

      (ok contribution-id)
    )
  )
)

(define-public (verify-contribution
  (contribution-id uint)
  (approved bool))
  (let
    (
      (contribution (unwrap! (map-get? contribution-records { contribution-id: contribution-id }) ERR-NOT-AUTHORIZED))
      (permissions (unwrap! (map-get? project-permissions { project-id: (get project-id contribution), contributor: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    (begin
      ;; Check review permissions
      (asserts! (get can-review permissions) ERR-NOT-AUTHORIZED)

      ;; Cannot verify own contributions
      (asserts! (not (is-eq tx-sender (get contributor contribution))) ERR-NOT-AUTHORIZED)

      ;; Update contribution verification
      (map-set contribution-records
        { contribution-id: contribution-id }
        (merge contribution {
          verified: approved,
          verified-by: (some tx-sender)
        })
      )

      (ok true)
    )
  )
)

(define-public (calculate-contribution-percentages (project-id uint))
  (let
    (
      (project (unwrap! (map-get? collaborative-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    )
    (begin
      ;; Only lead author or contract owner can calculate percentages
      (asserts! (or (is-eq tx-sender (get lead-author project))
                    (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)

      ;; This is a simplified implementation
      ;; In practice, this would calculate based on verified contributions
      (ok true)
    )
  )
)

(define-public (finalize-collaboration (project-id uint))
  (let
    (
      (project (unwrap! (map-get? collaborative-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
      (permissions (unwrap! (map-get? project-permissions { project-id: project-id, contributor: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    (begin
      ;; Check finalization permissions
      (asserts! (get can-finalize permissions) ERR-NOT-AUTHORIZED)

      ;; Check if project is in review status
      (asserts! (is-eq (get status project) STATUS-REVIEW) ERR-INVALID-INPUT)

      ;; Finalize project
      (map-set collaborative-projects
        { project-id: project-id }
        (merge project {
          status: STATUS-FINALIZED,
          finalization-date: (some block-height)
        })
      )

      ;; Update all contributors' stats
      (ok true)
    )
  )
)

;; Milestone Management
(define-public (create-milestone
  (project-id uint)
  (milestone-id uint)
  (title (string-ascii 100))
  (description (string-ascii 300))
  (target-date uint))
  (let
    (
      (permissions (unwrap! (map-get? project-permissions { project-id: project-id, contributor: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    (begin
      ;; Check edit permissions
      (asserts! (get can-edit permissions) ERR-NOT-AUTHORIZED)

      ;; Create milestone
      (map-set project-milestones
        { project-id: project-id, milestone-id: milestone-id }
        {
          title: title,
          description: description,
          target-date: target-date,
          completed: false,
          completed-by: none,
          completion-date: none
        }
      )

      (ok true)
    )
  )
)

(define-public (complete-milestone
  (project-id uint)
  (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? project-milestones { project-id: project-id, milestone-id: milestone-id }) ERR-NOT-AUTHORIZED))
      (permissions (unwrap! (map-get? project-permissions { project-id: project-id, contributor: tx-sender }) ERR-NOT-AUTHORIZED))
    )
    (begin
      ;; Check edit permissions
      (asserts! (get can-edit permissions) ERR-NOT-AUTHORIZED)

      ;; Mark milestone as completed
      (map-set project-milestones
        { project-id: project-id, milestone-id: milestone-id }
        (merge milestone {
          completed: true,
          completed-by: (some tx-sender),
          completion-date: (some block-height)
        })
      )

      (ok true)
    )
  )
)

;; Read-only Functions
(define-read-only (get-project-info (project-id uint))
  (map-get? collaborative-projects { project-id: project-id })
)

(define-read-only (get-contributor-info (project-id uint) (contributor principal))
  (map-get? project-contributors { project-id: project-id, contributor: contributor })
)

(define-read-only (get-contribution-record (contribution-id uint))
  (map-get? contribution-records { contribution-id: contribution-id })
)

(define-read-only (get-project-permissions (project-id uint) (contributor principal))
  (map-get? project-permissions { project-id: project-id, contributor: contributor })
)

(define-read-only (get-invitation-status (project-id uint) (invitee principal))
  (map-get? collaboration-invitations { project-id: project-id, invitee: invitee })
)

(define-read-only (get-milestone-info (project-id uint) (milestone-id uint))
  (map-get? project-milestones { project-id: project-id, milestone-id: milestone-id })
)

(define-read-only (get-contributor-stats (contributor principal))
  (map-get? contributor-stats { contributor: contributor })
)

(define-read-only (get-project-contributors (project-id uint))
  ;; Simplified implementation - would return list of all contributors
  (list
    { contributor: CONTRACT-OWNER, role: "lead-author" }
  )
)

(define-read-only (get-user-projects (user principal))
  ;; Simplified implementation - would return list of user's projects
  (list
    { project-id: u1, role: "lead-author", status: STATUS-ACTIVE }
  )
)

;; Helper Functions
(define-private (get-default-permissions (role (string-ascii 20)))
  (if (is-eq role "lead-author")
    { can-edit: true, can-review: true, can-invite: true, can-finalize: true }
    (if (is-eq role "co-author")
      { can-edit: true, can-review: true, can-invite: false, can-finalize: false }
      (if (is-eq role "editor")
        { can-edit: false, can-review: true, can-invite: false, can-finalize: false }
        { can-edit: false, can-review: false, can-invite: false, can-finalize: false }
      )
    )
  )
)

(define-private (update-contributor-stats
  (contributor principal)
  (projects-delta uint)
  (active-delta uint)
  (completed-delta uint))
  (let
    (
      (current-stats (default-to
        { total-projects: u0, active-projects: u0, completed-projects: u0, total-contributions: u0, reputation-score: u0 }
        (map-get? contributor-stats { contributor: contributor })))
    )
    (map-set contributor-stats
      { contributor: contributor }
      {
        total-projects: (+ (get total-projects current-stats) projects-delta),
        active-projects: (+ (get active-projects current-stats) active-delta),
        completed-projects: (+ (get completed-projects current-stats) completed-delta),
        total-contributions: (get total-contributions current-stats),
        reputation-score: (get reputation-score current-stats)
      }
    )
  )
)
