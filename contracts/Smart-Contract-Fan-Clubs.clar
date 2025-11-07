(define-constant ERR-NOT-AUTHORIZED u100)
(define-constant ERR-CLUB-NOT-FOUND u101)
(define-constant ERR-INSUFFICIENT-FUNDS u102)
(define-constant ERR-CLUB-FULL u103)
(define-constant ERR-ALREADY-MEMBER u104)
(define-constant ERR-NOT-MEMBER u105)
(define-constant ERR-PROPOSAL-NOT-FOUND u106)
(define-constant ERR-VOTING-ENDED u107)
(define-constant ERR-ALREADY-VOTED u108)
(define-constant ERR-INVALID-PARAMETERS u109)

(define-constant POINTS-JOIN-CLUB u50)
(define-constant POINTS-VOTE u25)
(define-constant POINTS-EARLY-ACCESS u100)
(define-constant POINTS-DISCOUNT-COST u200)
(define-constant POINTS-VOTING-BOOST-COST u500)
(define-constant ERR-INSUFFICIENT-POINTS u110)
(define-constant ERR-BOOST-ACTIVE u111)

(define-constant MILESTONE-MEMBERSHIP-30 u30)
(define-constant MILESTONE-MEMBERSHIP-90 u90)
(define-constant MILESTONE-MEMBERSHIP-365 u365)
(define-constant MILESTONE-VOTES-10 u10)
(define-constant MILESTONE-VOTES-50 u50)
(define-constant MILESTONE-CONTENT-25 u25)

(define-constant REFERRAL-POINTS-REWARD u150)
(define-constant REFERRAL-STX-PERCENTAGE u10)
(define-constant ERR-INVALID-REFERRER u112)
(define-constant ERR-SELF-REFERRAL u113)

(define-constant ERR-NOT-TIER-ELIGIBLE u114)
(define-constant ERR-TIER-CONTENT-LOCKED u115)

(define-constant TIER-BRONZE-BLOCKS u4320)
(define-constant TIER-SILVER-BLOCKS u12960)
(define-constant TIER-GOLD-BLOCKS u25920)

(define-constant TIER-BRONZE u1)
(define-constant TIER-SILVER u2)
(define-constant TIER-GOLD u3)

(define-constant BRONZE-VOTING-MULTIPLIER u1)
(define-constant SILVER-VOTING-MULTIPLIER u2)
(define-constant GOLD-VOTING-MULTIPLIER u3)

(define-data-var next-proposal-id uint u1)
(define-data-var next-release-id uint u1)

(define-data-var contract-owner principal tx-sender)
(define-data-var next-token-id uint u1)
(define-data-var club-creation-fee uint u1000000)

(define-non-fungible-token fan-club-nft uint)


(define-map clubs uint {
  artist: principal,
  name: (string-ascii 50),
  description: (string-ascii 200),
  max-supply: uint,
  current-supply: uint,
  price: uint,
  created-at: uint,
  active: bool
})

(define-map club-members {club-id: uint, member: principal} {
  token-id: uint,
  joined-at: uint,
  voting-power: uint
})

(define-map content-releases uint {
  club-id: uint,
  title: (string-ascii 100),
  content-hash: (string-ascii 64),
  release-type: (string-ascii 20),
  created-at: uint,
  early-access: bool
})

(define-map club-votes {proposal-id: uint, voter: principal} {
  vote: bool,
  voting-power: uint
})

(define-map proposals uint {
  club-id: uint,
  proposer: principal,
  title: (string-ascii 100),
  description: (string-ascii 300),
  vote-end: uint,
  yes-votes: uint,
  no-votes: uint,
  executed: bool
})



(define-public (create-club (name (string-ascii 50)) (description (string-ascii 200)) (max-supply uint) (price uint))
  (let ((club-id (var-get next-token-id)))
    (try! (stx-transfer? (var-get club-creation-fee) tx-sender (var-get contract-owner)))
    (map-set clubs club-id {
      artist: tx-sender,
      name: name,
      description: description,
      max-supply: max-supply,
      current-supply: u0,
      price: price,
      created-at: stacks-block-height,
      active: true
    })
    (var-set next-token-id (+ club-id u1))
    (ok club-id)
  )
)

(define-public (join-club (club-id uint))
  (let ((club (unwrap! (map-get? clubs club-id) (err ERR-CLUB-NOT-FOUND)))
        (token-id (var-get next-token-id)))
    (asserts! (get active club) (err ERR-CLUB-NOT-FOUND))
    (asserts! (< (get current-supply club) (get max-supply club)) (err ERR-CLUB-FULL))
    (asserts! (is-none (map-get? club-members {club-id: club-id, member: tx-sender})) (err ERR-ALREADY-MEMBER))
    
    (try! (stx-transfer? (get price club) tx-sender (get artist club)))
    (try! (nft-mint? fan-club-nft token-id tx-sender))
    
    (map-set club-members {club-id: club-id, member: tx-sender} {
      token-id: token-id,
      joined-at: stacks-block-height,
      voting-power: u1
    })
    
    (map-set clubs club-id (merge club {current-supply: (+ (get current-supply club) u1)}))
    (var-set next-token-id (+ token-id u1))
    (ok token-id)
  )
)

(define-public (release-content (club-id uint) (title (string-ascii 100)) (content-hash (string-ascii 64)) (release-type (string-ascii 20)) (early-access bool))
  (let ((club (unwrap! (map-get? clubs club-id) (err ERR-CLUB-NOT-FOUND)))
        (release-id (var-get next-release-id)))
    (asserts! (is-eq tx-sender (get artist club)) (err ERR-NOT-AUTHORIZED))
    
    (map-set content-releases release-id {
      club-id: club-id,
      title: title,
      content-hash: content-hash,
      release-type: release-type,
      created-at: stacks-block-height,
      early-access: early-access
    })
    
    (var-set next-release-id (+ release-id u1))
    (ok release-id)
  )
)

(define-public (create-proposal (club-id uint) (title (string-ascii 100)) (description (string-ascii 300)) (voting-period uint))
  (let ((proposal-id (var-get next-proposal-id)))
    (asserts! (is-some (map-get? club-members {club-id: club-id, member: tx-sender})) (err ERR-NOT-MEMBER))
    
    (map-set proposals proposal-id {
      club-id: club-id,
      proposer: tx-sender,
      title: title,
      description: description,
      vote-end: (+ stacks-block-height voting-period),
      yes-votes: u0,
      no-votes: u0,
      executed: false
    })
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) (err ERR-PROPOSAL-NOT-FOUND)))
        (member-data (unwrap! (map-get? club-members {club-id: (get club-id proposal), member: tx-sender}) (err ERR-NOT-MEMBER))))
    (asserts! (< stacks-block-height (get vote-end proposal)) (err ERR-VOTING-ENDED))
    (asserts! (is-none (map-get? club-votes {proposal-id: proposal-id, voter: tx-sender})) (err ERR-ALREADY-VOTED))
    
    (let ((voting-power (get voting-power member-data)))
      (map-set club-votes {proposal-id: proposal-id, voter: tx-sender} {
        vote: vote,
        voting-power: voting-power
      })
      
      (map-set proposals proposal-id 
        (if vote
          (merge proposal {yes-votes: (+ (get yes-votes proposal) voting-power)})
          (merge proposal {no-votes: (+ (get no-votes proposal) voting-power)})
        )
      )
    )
    (ok true)
  )
)

(define-read-only (get-club-info (club-id uint))
  (map-get? clubs club-id)
)

(define-read-only (get-member-info (club-id uint) (member principal))
  (map-get? club-members {club-id: club-id, member: member})
)

(define-read-only (get-content-release (release-id uint))
  (map-get? content-releases release-id)
)

(define-read-only (get-proposal-info (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (is-club-member (club-id uint) (member principal))
  (is-some (map-get? club-members {club-id: club-id, member: member}))
)

(define-read-only (can-access-content (release-id uint) (member principal))
  (let ((release (unwrap! (map-get? content-releases release-id) false)))
    (and 
      (is-club-member (get club-id release) member)
      (or 
        (not (get early-access release))
        (>= stacks-block-height (+ (get created-at release) u144))
      )
    )
  )
)

(define-public (set-club-creation-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-NOT-AUTHORIZED))
    (var-set club-creation-fee new-fee)
    (ok true)
  )
)

(define-public (toggle-club-status (club-id uint))
  (let ((club (unwrap! (map-get? clubs club-id) (err ERR-CLUB-NOT-FOUND))))
    (asserts! (is-eq tx-sender (get artist club)) (err ERR-NOT-AUTHORIZED))
    (map-set clubs club-id (merge club {active: (not (get active club))}))
    (ok true)
  )
)


(define-map member-points principal uint)
(define-map point-transactions {member: principal, tx-id: uint} {
  points: uint,
  action: (string-ascii 30),
  timestamp: uint
})
(define-map member-boosts principal {
  voting-boost: uint,
  boost-expires: uint
})

(define-data-var next-tx-id uint u1)

(define-private (award-points (member principal) (points uint) (action (string-ascii 30)))
  (let ((current-points (default-to u0 (map-get? member-points member)))
        (tx-id (var-get next-tx-id)))
    (map-set member-points member (+ current-points points))
    (map-set point-transactions {member: member, tx-id: tx-id} {
      points: points,
      action: action,
      timestamp: stacks-block-height
    })
    (var-set next-tx-id (+ tx-id u1))
    points
  )
)

(define-public (join-club-with-points (club-id uint))
  (let ((club (unwrap! (map-get? clubs club-id) (err ERR-CLUB-NOT-FOUND)))
        (token-id (var-get next-token-id)))
    (asserts! (get active club) (err ERR-CLUB-NOT-FOUND))
    (asserts! (< (get current-supply club) (get max-supply club)) (err ERR-CLUB-FULL))
    (asserts! (is-none (map-get? club-members {club-id: club-id, member: tx-sender})) (err ERR-ALREADY-MEMBER))
    
    (try! (stx-transfer? (get price club) tx-sender (get artist club)))
    (try! (nft-mint? fan-club-nft token-id tx-sender))
    
    (map-set club-members {club-id: club-id, member: tx-sender} {
      token-id: token-id,
      joined-at: stacks-block-height,
      voting-power: u1
    })
    
    (map-set clubs club-id (merge club {current-supply: (+ (get current-supply club) u1)}))
    (var-set next-token-id (+ token-id u1))
    (award-points tx-sender POINTS-JOIN-CLUB "club-join")
    (ok token-id)
  )
)

(define-public (vote-with-points (proposal-id uint) (vote bool))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) (err ERR-PROPOSAL-NOT-FOUND)))
        (member-data (unwrap! (map-get? club-members {club-id: (get club-id proposal), member: tx-sender}) (err ERR-NOT-MEMBER)))
        (boost-data (map-get? member-boosts tx-sender)))
    (asserts! (< stacks-block-height (get vote-end proposal)) (err ERR-VOTING-ENDED))
    (asserts! (is-none (map-get? club-votes {proposal-id: proposal-id, voter: tx-sender})) (err ERR-ALREADY-VOTED))
    
    (let ((base-voting-power (get voting-power member-data))
          (boost-power (if (and (is-some boost-data) 
                               (< stacks-block-height (get boost-expires (unwrap-panic boost-data))))
                         (get voting-boost (unwrap-panic boost-data))
                         u0))
          (total-voting-power (+ base-voting-power boost-power)))
      
      (map-set club-votes {proposal-id: proposal-id, voter: tx-sender} {
        vote: vote,
        voting-power: total-voting-power
      })
      
      (map-set proposals proposal-id 
        (if vote
          (merge proposal {yes-votes: (+ (get yes-votes proposal) total-voting-power)})
          (merge proposal {no-votes: (+ (get no-votes proposal) total-voting-power)})
        )
      )
      (award-points tx-sender POINTS-VOTE "proposal-vote")
      (ok true)
    )
  )
)

(define-public (redeem-club-discount (club-id uint))
  (let ((member-points-balance (default-to u0 (map-get? member-points tx-sender)))
        (club (unwrap! (map-get? clubs club-id) (err ERR-CLUB-NOT-FOUND)))
        (discounted-price (/ (* (get price club) u80) u100)))
    (asserts! (>= member-points-balance POINTS-DISCOUNT-COST) (err ERR-INSUFFICIENT-POINTS))
    (asserts! (get active club) (err ERR-CLUB-NOT-FOUND))
    (asserts! (< (get current-supply club) (get max-supply club)) (err ERR-CLUB-FULL))
    (asserts! (is-none (map-get? club-members {club-id: club-id, member: tx-sender})) (err ERR-ALREADY-MEMBER))
    
    (map-set member-points tx-sender (- member-points-balance POINTS-DISCOUNT-COST))
    (try! (stx-transfer? discounted-price tx-sender (get artist club)))
    
    (let ((token-id (var-get next-token-id)))
      (try! (nft-mint? fan-club-nft token-id tx-sender))
      (map-set club-members {club-id: club-id, member: tx-sender} {
        token-id: token-id,
        joined-at: stacks-block-height,
        voting-power: u1
      })
      (map-set clubs club-id (merge club {current-supply: (+ (get current-supply club) u1)}))
      (var-set next-token-id (+ token-id u1))
      (ok token-id)
    )
  )
)

(define-public (redeem-voting-boost)
  (let ((member-points-balance (default-to u0 (map-get? member-points tx-sender))))
    (asserts! (>= member-points-balance POINTS-VOTING-BOOST-COST) (err ERR-INSUFFICIENT-POINTS))
    (asserts! (is-none (map-get? member-boosts tx-sender)) (err ERR-BOOST-ACTIVE))
    
    (map-set member-points tx-sender (- member-points-balance POINTS-VOTING-BOOST-COST))
    (map-set member-boosts tx-sender {
      voting-boost: u2,
      boost-expires: (+ stacks-block-height u1440)
    })
    (ok true)
  )
)

(define-read-only (get-member-points (member principal))
  (default-to u0 (map-get? member-points member))
)

(define-read-only (get-member-boost-status (member principal))
  (map-get? member-boosts member)
)


(define-non-fungible-token milestone-badge uint)
(define-data-var next-badge-id uint u1)

(define-map member-milestones principal {
  membership-days: uint,
  votes-cast: uint,
  content-accessed: uint,
  last-milestone-check: uint,
  milestone-level: uint,
  bonus-voting-power: uint
})

(define-map milestone-badges uint {
  recipient: principal,
  milestone-type: (string-ascii 20),
  milestone-level: uint,
  awarded-at: uint
})


(define-public (check-and-award-milestones (member principal))
  (let ((milestone-data (default-to {membership-days: u0, votes-cast: u0, content-accessed: u0, last-milestone-check: u0, milestone-level: u0, bonus-voting-power: u0} 
                                   (map-get? member-milestones member))))
    (let ((current-level (get milestone-level milestone-data))
          (membership-days (get membership-days milestone-data))
          (votes-cast (get votes-cast milestone-data))
          (content-accessed (get content-accessed milestone-data)))
      
      (let ((new-level (calculate-milestone-level membership-days votes-cast content-accessed))
            (bonus-power (calculate-bonus-voting-power membership-days votes-cast)))
        
        (if (> new-level current-level)
          (begin
            (try! (mint-milestone-badge member new-level))
            (map-set member-milestones member (merge milestone-data {
              milestone-level: new-level,
              bonus-voting-power: bonus-power,
              last-milestone-check: stacks-block-height
            }))
            (ok true))
          (ok false))))))

(define-private (calculate-milestone-level (membership-days uint) (votes-cast uint) (content-accessed uint))
  (let ((membership-score (if (>= membership-days MILESTONE-MEMBERSHIP-365) u300
                            (if (>= membership-days MILESTONE-MEMBERSHIP-90) u200
                              (if (>= membership-days MILESTONE-MEMBERSHIP-30) u100 u0))))
        (voting-score (if (>= votes-cast MILESTONE-VOTES-50) u200
                        (if (>= votes-cast MILESTONE-VOTES-10) u100 u0)))
        (content-score (if (>= content-accessed MILESTONE-CONTENT-25) u100 u0)))
    (/ (+ membership-score voting-score content-score) u100)
  )
)

(define-private (calculate-bonus-voting-power (membership-days uint) (votes-cast uint))
  (let ((membership-bonus (if (>= membership-days MILESTONE-MEMBERSHIP-365) u3
                            (if (>= membership-days MILESTONE-MEMBERSHIP-90) u2
                              (if (>= membership-days MILESTONE-MEMBERSHIP-30) u1 u0))))
        (voting-bonus (if (>= votes-cast MILESTONE-VOTES-50) u2
                        (if (>= votes-cast MILESTONE-VOTES-10) u1 u0))))
    (+ membership-bonus voting-bonus)
  )
)

(define-private (mint-milestone-badge (recipient principal) (milestone-level uint))
  (let ((badge-id (var-get next-badge-id)))
    (try! (nft-mint? milestone-badge badge-id recipient))
    (map-set milestone-badges badge-id {
      recipient: recipient,
      milestone-type: "achievement",
      milestone-level: milestone-level,
      awarded-at: stacks-block-height
    })
    (var-set next-badge-id (+ badge-id u1))
    (ok badge-id)
  )
)

(define-public (update-member-activity (member principal) (activity-type (string-ascii 15)))
  (let ((milestone-data (default-to {membership-days: u0, votes-cast: u0, content-accessed: u0, last-milestone-check: u0, milestone-level: u0, bonus-voting-power: u0}
                                   (map-get? member-milestones member))))
    (let ((updated-data (if (is-eq activity-type "vote")
                          (merge milestone-data {votes-cast: (+ (get votes-cast milestone-data) u1)})
                          (if (is-eq activity-type "content")
                            (merge milestone-data {content-accessed: (+ (get content-accessed milestone-data) u1)})
                            milestone-data))))
      (map-set member-milestones member updated-data)
      (ok true)
    )
  )
)

(define-read-only (get-member-milestones (member principal))
  (map-get? member-milestones member)
)

(define-read-only (get-milestone-badge-info (badge-id uint))
  (map-get? milestone-badges badge-id)
)

(define-read-only (get-member-total-voting-power (club-id uint) (member principal))
  (let ((member-data (map-get? club-members {club-id: club-id, member: member}))
        (milestone-data (map-get? member-milestones member)))
    (match member-data
      some-member-info (let ((base-power (get voting-power some-member-info))
                            (bonus-power (match milestone-data
                                         some-milestone-info (get bonus-voting-power some-milestone-info)
                                         u0)))
                          (+ base-power bonus-power))
      u0)
  )
)


(define-map member-referrals principal {
  total-referrals: uint,
  total-earnings: uint,
  referral-points-earned: uint
})

(define-map referral-relationships {club-id: uint, member: principal} principal)

(define-public (join-club-with-referral (club-id uint) (referrer principal))
  (let ((club (unwrap! (map-get? clubs club-id) (err ERR-CLUB-NOT-FOUND)))
        (token-id (var-get next-token-id))
        (referrer-membership (map-get? club-members {club-id: club-id, member: referrer})))
    (asserts! (get active club) (err ERR-CLUB-NOT-FOUND))
    (asserts! (< (get current-supply club) (get max-supply club)) (err ERR-CLUB-FULL))
    (asserts! (is-none (map-get? club-members {club-id: club-id, member: tx-sender})) 
              (err ERR-ALREADY-MEMBER))
    (asserts! (not (is-eq tx-sender referrer)) (err ERR-SELF-REFERRAL))
    (asserts! (is-some referrer-membership) (err ERR-INVALID-REFERRER))
    
    (let ((membership-price (get price club))
          (referral-reward (/ (* membership-price REFERRAL-STX-PERCENTAGE) u100))
          (artist-payment (- membership-price referral-reward)))
      
      (try! (stx-transfer? artist-payment tx-sender (get artist club)))
      (try! (stx-transfer? referral-reward tx-sender referrer))
      (try! (nft-mint? fan-club-nft token-id tx-sender))
      
      (map-set club-members {club-id: club-id, member: tx-sender} {
        token-id: token-id,
        joined-at: stacks-block-height,
        voting-power: u1
      })
      
      (map-set clubs club-id (merge club {current-supply: (+ (get current-supply club) u1)}))
      (var-set next-token-id (+ token-id u1))
      
      (map-set referral-relationships {club-id: club-id, member: tx-sender} referrer)
      
      (let ((referrer-stats (default-to {total-referrals: u0, total-earnings: u0, 
                                         referral-points-earned: u0} 
                                        (map-get? member-referrals referrer))))
        (map-set member-referrals referrer {
          total-referrals: (+ (get total-referrals referrer-stats) u1),
          total-earnings: (+ (get total-earnings referrer-stats) referral-reward),
          referral-points-earned: (+ (get referral-points-earned referrer-stats) 
                                    REFERRAL-POINTS-REWARD)
        })
        (award-points referrer REFERRAL-POINTS-REWARD "referral-bonus")
      )
      (ok token-id)
    )
  )
)

(define-read-only (get-referral-stats (member principal))
  (map-get? member-referrals member)
)

(define-read-only (get-referrer (club-id uint) (member principal))
  (map-get? referral-relationships {club-id: club-id, member: member})
)


(define-map member-tiers {club-id: uint, member: principal} {
  current-tier: uint,
  tier-upgraded-at: uint,
  total-tier-points: uint
})

(define-map tier-exclusive-content uint {
  release-id: uint,
  minimum-tier: uint,
  tier-bonus-points: uint
})

(define-private (calculate-tier-from-duration (blocks-elapsed uint))
  (if (>= blocks-elapsed TIER-GOLD-BLOCKS)
    TIER-GOLD
    (if (>= blocks-elapsed TIER-SILVER-BLOCKS)
      TIER-SILVER
      (if (>= blocks-elapsed TIER-BRONZE-BLOCKS)
        TIER-BRONZE
        u0))))

(define-private (get-tier-voting-multiplier (tier uint))
  (if (is-eq tier TIER-GOLD)
    GOLD-VOTING-MULTIPLIER
    (if (is-eq tier TIER-SILVER)
      SILVER-VOTING-MULTIPLIER
      BRONZE-VOTING-MULTIPLIER)))

(define-public (upgrade-membership-tier (club-id uint))
  (let ((member-data (unwrap! (map-get? club-members {club-id: club-id, member: tx-sender}) 
                              (err ERR-NOT-MEMBER)))
        (blocks-elapsed (- stacks-block-height (get joined-at member-data)))
        (calculated-tier (calculate-tier-from-duration blocks-elapsed))
        (current-tier-data (map-get? member-tiers {club-id: club-id, member: tx-sender})))
    (asserts! (> calculated-tier u0) (err ERR-NOT-TIER-ELIGIBLE))
    (let ((existing-tier (match current-tier-data
                           some-data (get current-tier some-data)
                           u0))
          (existing-points (match current-tier-data
                             some-data (get total-tier-points some-data)
                             u0)))
      (asserts! (> calculated-tier existing-tier) (err ERR-NOT-TIER-ELIGIBLE))
      (let ((tier-multiplier (get-tier-voting-multiplier calculated-tier))
            (new-voting-power (* (get voting-power member-data) tier-multiplier)))
        (map-set member-tiers {club-id: club-id, member: tx-sender} {
          current-tier: calculated-tier,
          tier-upgraded-at: stacks-block-height,
          total-tier-points: (+ existing-points (* calculated-tier u100))
        })
        (map-set club-members {club-id: club-id, member: tx-sender}
          (merge member-data {voting-power: new-voting-power}))
        (ok calculated-tier)))))

(define-read-only (get-member-tier (club-id uint) (member principal))
  (default-to {current-tier: u0, tier-upgraded-at: u0, total-tier-points: u0}
    (map-get? member-tiers {club-id: club-id, member: member})))

(define-read-only (check-tier-eligibility (club-id uint) (member principal))
  (match (map-get? club-members {club-id: club-id, member: member})
    member-data (let ((blocks-elapsed (- stacks-block-height (get joined-at member-data))))
                  (calculate-tier-from-duration blocks-elapsed))
    u0))