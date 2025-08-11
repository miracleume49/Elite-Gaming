;; Decentralized Competitive Gaming Tournament Platform Smart Contract
;; A blockchain-based tournament management system that enables skill-based matchmaking,
;; automated bracket organization, transparent rating systems, and secure prize pool distribution.
;; Players can register, join tournaments based on skill level, compete in matches,
;; and have their ratings automatically updated based on performance.

;; PLATFORM CONFIGURATION VARIABLES

(define-data-var tournament-registration-fee uint u1000)
(define-data-var platform-admin-address principal tx-sender)
(define-data-var tournament-platform-enabled bool true)
(define-data-var next-available-match-id uint u1)

;; DATA STRUCTURES AND MAPS

;; Comprehensive player profile containing all gaming statistics and status
(define-map registered-player-profiles
  { player-address: principal }
  {
    skill-rating-points: uint,
    total-wins: uint,
    total-losses: uint,
    last-activity-block: uint,
    current-tournament-status: (string-ascii 20)
  }
)

;; Skill-based tournament brackets for balanced competitive matchmaking
(define-map skill-based-tournament-brackets
  { skill-bracket-tier: uint }
  { active-bracket-participants: (list 50 principal) }
)

;; Complete tournament match records with participant and outcome tracking
(define-map tournament-match-records
  { match-identifier: uint }
  {
    first-competitor: principal,
    second-competitor: principal,
    match-winner: (optional principal),
    match-creation-block: uint
  }
)

;; ERROR CONSTANTS

(define-constant ERR-UNAUTHORIZED-ACCESS u1001)
(define-constant ERR-PLAYER-PROFILE-NOT-FOUND u1002)
(define-constant ERR-PLAYER-PROFILE-ALREADY-EXISTS u1003)
(define-constant ERR-ALREADY-REGISTERED-IN-TOURNAMENT u1004)
(define-constant ERR-NOT-REGISTERED-IN-TOURNAMENT-QUEUE u1005)
(define-constant ERR-TOURNAMENT-BRACKET-AT-CAPACITY u1006)
(define-constant ERR-INVALID-SKILL-RATING-VALUE u1007)
(define-constant ERR-INSUFFICIENT-BALANCE-FOR-ENTRY u1008)
(define-constant ERR-PLATFORM-UNDER-MAINTENANCE u1009)
(define-constant ERR-TOURNAMENT-MATCH-NOT-FOUND u1010)
(define-constant ERR-INVALID-MATCH-IDENTIFIER u1011)
(define-constant ERR-INVALID-REGISTRATION-FEE-AMOUNT u1012)
(define-constant ERR-SKILL-BRACKET-OUT-OF-BOUNDS u1013)

;; UTILITY AND HELPER FUNCTIONS

;; Calculate appropriate skill bracket tier based on player's rating points
(define-private (calculate-skill-bracket-tier (player-skill-rating uint))
  (/ player-skill-rating u100)
)

;; Filter function to exclude the current transaction sender from lists
(define-private (exclude-current-transaction-sender (potential-match-opponent principal))
  (not (is-eq potential-match-opponent tx-sender))
)

;; Verify if a specific player is registered in a particular tournament bracket
(define-private (check-player-bracket-registration (target-player-address principal) (target-bracket-tier uint))
  (match (map-get? skill-based-tournament-brackets { skill-bracket-tier: target-bracket-tier })
    bracket-information (is-some (index-of? (get active-bracket-participants bracket-information) target-player-address))
    false
  )
)

;; Retrieve the complete list of players currently in a specific bracket
(define-private (fetch-bracket-participant-list (target-bracket-tier uint))
  (match (map-get? skill-based-tournament-brackets { skill-bracket-tier: target-bracket-tier })
    bracket-data (get active-bracket-participants bracket-data)
    (list)
  )
)

;; Add a new player to the appropriate tournament bracket
(define-private (register-player-in-bracket (new-participant principal) (target-bracket-tier uint))
  (let ((current-bracket-participants (fetch-bracket-participant-list target-bracket-tier)))
    (if (>= (len current-bracket-participants) u49)
      (err ERR-TOURNAMENT-BRACKET-AT-CAPACITY)
      (ok (map-set skill-based-tournament-brackets 
        { skill-bracket-tier: target-bracket-tier } 
        { active-bracket-participants: (unwrap! (as-max-len? (append current-bracket-participants new-participant) u50) 
                                                (err ERR-TOURNAMENT-BRACKET-AT-CAPACITY)) }
      ))
    )
  )
)

;; Remove a player from their current tournament bracket
(define-private (unregister-player-from-bracket (departing-participant principal) (target-bracket-tier uint))
  (let ((current-bracket-participants (fetch-bracket-participant-list target-bracket-tier)))
    (if (is-some (index-of? current-bracket-participants departing-participant))
      (ok (map-set skill-based-tournament-brackets
        { skill-bracket-tier: target-bracket-tier }
        { active-bracket-participants: (filter exclude-current-transaction-sender current-bracket-participants) }
      ))
      (err ERR-NOT-REGISTERED-IN-TOURNAMENT-QUEUE)
    )
  )
)

;; Verify if the current transaction sender has administrative privileges
(define-private (verify-admin-privileges)
  (is-eq tx-sender (var-get platform-admin-address))
)

;; Validate that a tournament match identifier exists and is valid
(define-private (validate-tournament-match-id (match-identifier uint))
  (and 
    (> match-identifier u0)
    (< match-identifier (var-get next-available-match-id))
    (is-some (map-get? tournament-match-records { match-identifier: match-identifier }))
  )
)

;; Verify that a bracket tier value is within acceptable bounds
(define-private (validate-bracket-tier-bounds (bracket-tier-value uint))
  (and (>= bracket-tier-value u0) (<= bracket-tier-value u100))
)

;; PLAYER REGISTRATION AND PROFILE MANAGEMENT

;; Register a new player profile with default competitive statistics
(define-public (create-player-gaming-profile)
  (let ((registering-player-address tx-sender))
    (if (is-some (map-get? registered-player-profiles { player-address: registering-player-address }))
      (err ERR-PLAYER-PROFILE-ALREADY-EXISTS)
      (ok (map-set registered-player-profiles
        { player-address: registering-player-address }
        {
          skill-rating-points: u1000,
          total-wins: u0,
          total-losses: u0,
          last-activity-block: block-height,
          current-tournament-status: "available-for-play"
        }
      ))
    )
  )
)

;; Join the tournament matchmaking queue based on skill rating
(define-public (enter-tournament-matchmaking-queue)
  (let (
    (participating-player-address tx-sender)
    (player-profile-data (map-get? registered-player-profiles { player-address: participating-player-address }))
  )
    (asserts! (var-get tournament-platform-enabled) (err ERR-PLATFORM-UNDER-MAINTENANCE))
    (asserts! (is-some player-profile-data) (err ERR-PLAYER-PROFILE-NOT-FOUND))
    
    (let (
      (current-skill-rating (get skill-rating-points (unwrap! player-profile-data (err ERR-PLAYER-PROFILE-NOT-FOUND))))
      (appropriate-bracket-tier (calculate-skill-bracket-tier current-skill-rating))
      (required-registration-fee (var-get tournament-registration-fee))
    )
      (asserts! (not (check-player-bracket-registration participating-player-address appropriate-bracket-tier)) 
                (err ERR-ALREADY-REGISTERED-IN-TOURNAMENT))
      (asserts! (>= (stx-get-balance participating-player-address) required-registration-fee) 
                (err ERR-INSUFFICIENT-BALANCE-FOR-ENTRY))
      
      ;; Transfer tournament entry fee to platform contract
      (try! (stx-transfer? required-registration-fee participating-player-address (as-contract tx-sender)))
      
      ;; Update player status to indicate tournament queue participation
      (map-set registered-player-profiles
        { player-address: participating-player-address }
        (merge (unwrap! player-profile-data (err ERR-PLAYER-PROFILE-NOT-FOUND))
               { last-activity-block: block-height, current-tournament-status: "queued-for-match" })
      )
      
      ;; Register player in the appropriate skill-based tournament bracket
      (try! (register-player-in-bracket participating-player-address appropriate-bracket-tier))
      (ok true)
    )
  )
)

;; Exit the tournament matchmaking queue
(define-public (exit-tournament-matchmaking-queue)
  (let (
    (withdrawing-player-address tx-sender)
    (player-profile-data (map-get? registered-player-profiles { player-address: withdrawing-player-address }))
  )
    (asserts! (var-get tournament-platform-enabled) (err ERR-PLATFORM-UNDER-MAINTENANCE))
    (asserts! (is-some player-profile-data) (err ERR-PLAYER-PROFILE-NOT-FOUND))
    
    (let (
      (current-skill-rating (get skill-rating-points (unwrap! player-profile-data (err ERR-PLAYER-PROFILE-NOT-FOUND))))
      (appropriate-bracket-tier (calculate-skill-bracket-tier current-skill-rating))
    )
      (asserts! (check-player-bracket-registration withdrawing-player-address appropriate-bracket-tier) 
                (err ERR-NOT-REGISTERED-IN-TOURNAMENT-QUEUE))
      
      ;; Update player status to indicate availability for future tournaments
      (map-set registered-player-profiles
        { player-address: withdrawing-player-address }
        (merge (unwrap! player-profile-data (err ERR-PLAYER-PROFILE-NOT-FOUND))
               { current-tournament-status: "available-for-play" })
      )
      
      ;; Remove player from their current tournament bracket
      (try! (unregister-player-from-bracket withdrawing-player-address appropriate-bracket-tier))
      (ok true)
    )
  )
)

;; TOURNAMENT MATCH CREATION AND MANAGEMENT

;; Initialize a new tournament match between two qualified competitors
(define-public (initialize-tournament-match (first-competitor-address principal) (second-competitor-address principal))
  (let (
    (match-creator-address tx-sender)
    (new-match-identifier (var-get next-available-match-id))
  )
    (asserts! (var-get tournament-platform-enabled) (err ERR-PLATFORM-UNDER-MAINTENANCE))
    (asserts! (or (verify-admin-privileges) 
                  (is-eq match-creator-address first-competitor-address) 
                  (is-eq match-creator-address second-competitor-address)) 
              (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (is-some (map-get? registered-player-profiles { player-address: first-competitor-address })) 
              (err ERR-PLAYER-PROFILE-NOT-FOUND))
    (asserts! (is-some (map-get? registered-player-profiles { player-address: second-competitor-address })) 
              (err ERR-PLAYER-PROFILE-NOT-FOUND))
    
    ;; Update both competitors' status to indicate active tournament participation
    (map-set registered-player-profiles
      { player-address: first-competitor-address }
      (merge (unwrap! (map-get? registered-player-profiles { player-address: first-competitor-address }) 
                     (err ERR-PLAYER-PROFILE-NOT-FOUND))
             { current-tournament-status: "actively-competing" })
    )
    
    (map-set registered-player-profiles
      { player-address: second-competitor-address }
      (merge (unwrap! (map-get? registered-player-profiles { player-address: second-competitor-address }) 
                     (err ERR-PLAYER-PROFILE-NOT-FOUND))
             { current-tournament-status: "actively-competing" })
    )
    
    ;; Create comprehensive tournament match record
    (map-set tournament-match-records
      { match-identifier: new-match-identifier }
      {
        first-competitor: first-competitor-address,
        second-competitor: second-competitor-address,
        match-winner: none,
        match-creation-block: block-height
      }
    )
    
    ;; Increment the match identifier counter for future matches
    (var-set next-available-match-id (+ new-match-identifier u1))
    (ok new-match-identifier)
  )
)

;; Record the final results of a completed tournament match and update player ratings
(define-public (finalize-tournament-match-results (completed-match-id uint) (victorious-competitor principal))
  (let ((result-submitter-address tx-sender))
    (asserts! (var-get tournament-platform-enabled) (err ERR-PLATFORM-UNDER-MAINTENANCE))
    (asserts! (validate-tournament-match-id completed-match-id) (err ERR-INVALID-MATCH-IDENTIFIER))
    
    (let (
      (match-details (unwrap! (map-get? tournament-match-records { match-identifier: completed-match-id }) 
                              (err ERR-TOURNAMENT-MATCH-NOT-FOUND)))
      (first-competitor-address (get first-competitor match-details))
      (second-competitor-address (get second-competitor match-details))
    )
      ;; Verify that the result submitter is authorized to report results
      (asserts! (or (verify-admin-privileges) 
                    (is-eq result-submitter-address first-competitor-address) 
                    (is-eq result-submitter-address second-competitor-address)) 
                (err ERR-UNAUTHORIZED-ACCESS))
      
      ;; Validate that the declared winner actually participated in the match
      (asserts! (or (is-eq victorious-competitor first-competitor-address) 
                    (is-eq victorious-competitor second-competitor-address)) 
                (err ERR-UNAUTHORIZED-ACCESS))
      
      ;; Update match record with the final winner
      (map-set tournament-match-records
        { match-identifier: completed-match-id }
        (merge match-details { match-winner: (some victorious-competitor) })
      )
      
      ;; Calculate skill rating adjustments and update both player profiles
      (let (
        (defeated-competitor (if (is-eq victorious-competitor first-competitor-address) second-competitor-address first-competitor-address))
        (winner-profile-data (unwrap! (map-get? registered-player-profiles { player-address: victorious-competitor }) 
                                      (err ERR-PLAYER-PROFILE-NOT-FOUND)))
        (loser-profile-data (unwrap! (map-get? registered-player-profiles { player-address: defeated-competitor }) 
                                     (err ERR-PLAYER-PROFILE-NOT-FOUND)))
        (winner-updated-rating (+ (get skill-rating-points winner-profile-data) u25))
        (loser-updated-rating (if (> (get skill-rating-points loser-profile-data) u25) 
                              (- (get skill-rating-points loser-profile-data) u25) 
                              u1))
      )
        ;; Update victorious competitor's profile with improved statistics
        (map-set registered-player-profiles
          { player-address: victorious-competitor }
          (merge winner-profile-data {
            skill-rating-points: winner-updated-rating,
            total-wins: (+ (get total-wins winner-profile-data) u1),
            current-tournament-status: "available-for-play",
            last-activity-block: block-height
          })
        )
        
        ;; Update defeated competitor's profile with loss recorded
        (map-set registered-player-profiles
          { player-address: defeated-competitor }
          (merge loser-profile-data {
            skill-rating-points: loser-updated-rating,
            total-losses: (+ (get total-losses loser-profile-data) u1),
            current-tournament-status: "available-for-play",
            last-activity-block: block-height
          })
        )
        
        (ok true)
      )
    )
  )
)

;; Automated matchmaking system to find suitable opponents within skill brackets
(define-public (discover-tournament-opponent)
  (let (
    (matchmaking-player-address tx-sender)
    (player-profile-information (map-get? registered-player-profiles { player-address: matchmaking-player-address }))
  )
    (asserts! (var-get tournament-platform-enabled) (err ERR-PLATFORM-UNDER-MAINTENANCE))
    (asserts! (is-some player-profile-information) (err ERR-PLAYER-PROFILE-NOT-FOUND))
    
    (let (
      (player-skill-rating (get skill-rating-points (unwrap! player-profile-information (err ERR-PLAYER-PROFILE-NOT-FOUND))))
      (player-bracket-tier (calculate-skill-bracket-tier player-skill-rating))
      (available-opponents-list (fetch-bracket-participant-list player-bracket-tier))
    )
      (if (> (len available-opponents-list) u1)
        (let (
          (randomization-seed (default-to u0 (get-block-info? time (- block-height u1))))
          (opponent-selection-index (mod randomization-seed (len available-opponents-list)))
          (selected-opponent (element-at available-opponents-list opponent-selection-index))
        )
          (if (and (is-some selected-opponent) 
                   (not (is-eq (unwrap! selected-opponent (err ERR-PLAYER-PROFILE-NOT-FOUND)) 
                              matchmaking-player-address)))
            (initialize-tournament-match matchmaking-player-address 
                                       (unwrap! selected-opponent (err ERR-PLAYER-PROFILE-NOT-FOUND)))
            (err ERR-UNAUTHORIZED-ACCESS)
          )
        )
        (err ERR-NOT-REGISTERED-IN-TOURNAMENT-QUEUE)
      )
    )
  )
)

;; PUBLIC QUERY FUNCTIONS

;; Retrieve comprehensive player profile information
(define-read-only (fetch-player-profile-information (queried-player-address principal))
  (map-get? registered-player-profiles { player-address: queried-player-address })
)

;; Retrieve detailed tournament match information
(define-read-only (fetch-tournament-match-details (queried-match-id uint))
  (map-get? tournament-match-records { match-identifier: queried-match-id })
)

;; Get list of all players currently registered in a specific skill bracket
(define-read-only (fetch-skill-bracket-participants (queried-bracket-tier uint))
  (fetch-bracket-participant-list queried-bracket-tier)
)

;; Calculate the appropriate bracket tier for a given skill rating
(define-read-only (calculate-bracket-tier-for-rating (skill-rating-value uint))
  (calculate-skill-bracket-tier skill-rating-value)
)

;; Get the current tournament registration fee amount
(define-read-only (fetch-current-registration-fee)
  (var-get tournament-registration-fee)
)

;; Check if the tournament platform is currently operational
(define-read-only (check-platform-operational-status)
  (var-get tournament-platform-enabled)
)

;; Get the current platform administrator address
(define-read-only (fetch-platform-administrator-address)
  (var-get platform-admin-address)
)

;; ADMINISTRATIVE PLATFORM MANAGEMENT FUNCTIONS

;; Update the tournament registration fee (admin only)
(define-public (modify-tournament-registration-fee (updated-fee-amount uint))
  (begin
    (asserts! (verify-admin-privileges) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (and (>= updated-fee-amount u0) (<= updated-fee-amount u10000000)) 
              (err ERR-INVALID-REGISTRATION-FEE-AMOUNT))
    (ok (var-set tournament-registration-fee updated-fee-amount))
  )
)

;; Transfer platform administrative control to a new administrator
(define-public (transfer-administrative-control (new-administrator-address principal))
  (begin
    (asserts! (verify-admin-privileges) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (not (is-eq new-administrator-address 'SP000000000000000000002Q6VF78)) 
              (err ERR-UNAUTHORIZED-ACCESS))
    (ok (var-set platform-admin-address new-administrator-address))
  )
)

;; Enable or disable the entire tournament platform system
(define-public (toggle-platform-operational-status (platform-enabled-status bool))
  (begin
    (asserts! (verify-admin-privileges) (err ERR-UNAUTHORIZED-ACCESS))
    (ok (var-set tournament-platform-enabled platform-enabled-status))
  )
)

;; Clear all participants from a specific tournament bracket
(define-public (reset-tournament-bracket-participants (target-bracket-tier uint))
  (begin
    (asserts! (verify-admin-privileges) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (validate-bracket-tier-bounds target-bracket-tier) (err ERR-SKILL-BRACKET-OUT-OF-BOUNDS))
    (ok (map-set skill-based-tournament-brackets 
         { skill-bracket-tier: target-bracket-tier } 
         { active-bracket-participants: (list) }))
  )
)

;; Manually adjust a player's skill rating (admin only)
(define-public (modify-player-skill-rating (target-player-address principal) (adjusted-rating-value uint))
  (begin
    (asserts! (verify-admin-privileges) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (not (is-eq target-player-address 'SP000000000000000000002Q6VF78)) 
              (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (is-some (map-get? registered-player-profiles { player-address: target-player-address })) 
              (err ERR-PLAYER-PROFILE-NOT-FOUND))
    (asserts! (> adjusted-rating-value u0) (err ERR-INVALID-SKILL-RATING-VALUE))
    
    (let ((player-profile-data (unwrap! (map-get? registered-player-profiles { player-address: target-player-address }) 
                                       (err ERR-PLAYER-PROFILE-NOT-FOUND))))
      (ok (map-set registered-player-profiles
        { player-address: target-player-address }
        (merge player-profile-data { skill-rating-points: adjusted-rating-value })
      ))
    )
  )
)

;; Withdraw accumulated platform fees to administrator address
(define-public (withdraw-accumulated-platform-revenue (withdrawal-amount uint))
  (begin
    (asserts! (verify-admin-privileges) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (<= withdrawal-amount (stx-get-balance (as-contract tx-sender))) 
              (err ERR-INSUFFICIENT-BALANCE-FOR-ENTRY))
    
    (as-contract (stx-transfer? withdrawal-amount tx-sender (var-get platform-admin-address)))
  )
)