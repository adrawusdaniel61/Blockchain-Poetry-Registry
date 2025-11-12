(define-constant ERR_INVALID_POEM u100)
(define-constant ERR_POEM_NOT_FOUND u101)
(define-constant ERR_UNAUTHORIZED u102)
(define-constant ERR_INVALID_INPUT u103)

(define-constant ERR_INVALID_PARENT_POEM u104)
(define-constant ERR_SELF_REFERENCE u105)

(define-constant ERR_COLLECTION_NOT_FOUND u106)
(define-constant ERR_COLLECTION_LIMIT u107)
(define-constant ERR_DUPLICATE_POEM_IN_COLLECTION u108)

(define-data-var collection-counter uint u0)

(define-data-var poem-counter uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map poems
  {poem-id: uint}
  {
    title: (string-ascii 100),
    content: (string-utf8 1000),
    author: principal,
    timestamp: uint,
    block-height: uint
  }
)

(define-map author-poems
  {author: principal}
  {poem-ids: (list 100 uint)}
)

(define-map poem-metadata
  {poem-id: uint}
  {
    likes: uint,
    views: uint,
    featured: bool
  }
)

(define-private (is-valid-string (str (string-ascii 100)))
  (> (len str) u0)
)

(define-private (is-valid-content (content (string-utf8 1000)))
  (and (> (len content) u0) (<= (len content) u1000))
)

(define-read-only (get-poem (poem-id uint))
  (match (map-get? poems {poem-id: poem-id})
    poem (ok poem)
    (err ERR_POEM_NOT_FOUND)
  )
)

(define-read-only (get-poem-metadata (poem-id uint))
  (match (map-get? poem-metadata {poem-id: poem-id})
    metadata (ok metadata)
    (err ERR_POEM_NOT_FOUND)
  )
)

(define-read-only (get-author-poems (author principal))
  (default-to {poem-ids: (list)} (map-get? author-poems {author: author}))
)

(define-read-only (get-total-poems)
  (var-get poem-counter)
)

(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

(define-public (submit-poem (title (string-ascii 100)) (content (string-utf8 1000)))
  (let
    (
      (new-poem-id (+ (var-get poem-counter) u1))
      (current-block stacks-block-height)
      (timestamp (unwrap-panic (get-stacks-block-info? time current-block)))
    )
    (asserts! (is-valid-string title) (err ERR_INVALID_INPUT))
    (asserts! (is-valid-content content) (err ERR_INVALID_INPUT))
    
    (map-set poems
      {poem-id: new-poem-id}
      {
        title: title,
        content: content,
        author: tx-sender,
        timestamp: timestamp,
        block-height: current-block
      }
    )
    
    (map-set poem-metadata
      {poem-id: new-poem-id}
      {
        likes: u0,
        views: u0,
        featured: false
      }
    )
    
    (let
      (
        (current-poems (get poem-ids (get-author-poems tx-sender)))
        (updated-poems (unwrap-panic (as-max-len? (append current-poems new-poem-id) u100)))
      )
      (map-set author-poems
        {author: tx-sender}
        {poem-ids: updated-poems}
      )
    )
    
    (var-set poem-counter new-poem-id)
    (ok new-poem-id)
  )
)

(define-public (like-poem (poem-id uint))
  (match (map-get? poem-metadata {poem-id: poem-id})
    metadata
    (begin
      (map-set poem-metadata
        {poem-id: poem-id}
        (merge metadata {likes: (+ (get likes metadata) u1)})
      )
      (ok true)
    )
    (err ERR_POEM_NOT_FOUND)
  )
)

(define-public (view-poem (poem-id uint))
  (match (map-get? poem-metadata {poem-id: poem-id})
    metadata
    (begin
      (map-set poem-metadata
        {poem-id: poem-id}
        (merge metadata {views: (+ (get views metadata) u1)})
      )
      (get-poem poem-id)
    )
    (err ERR_POEM_NOT_FOUND)
  )
)

(define-public (feature-poem (poem-id uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR_UNAUTHORIZED))
    (match (map-get? poem-metadata {poem-id: poem-id})
      metadata
      (begin
        (map-set poem-metadata
          {poem-id: poem-id}
          (merge metadata {featured: true})
        )
        (ok true)
      )
      (err ERR_POEM_NOT_FOUND)
    )
  )
)

(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR_UNAUTHORIZED))
    (var-set contract-owner new-owner)
    (ok true)
  )
)

(define-read-only (get-poems-by-author-paginated (author principal) (offset uint) (limit uint))
  (let
    (
      (author-poem-ids (get poem-ids (get-author-poems author)))
      (total-poems (len author-poem-ids))
    )
    (if (>= offset total-poems)
      (ok (list))
      (let
        (
          (end-index (if (> (+ offset limit) total-poems) total-poems (+ offset limit)))
          (slice-ids (unwrap-panic (slice? author-poem-ids offset end-index)))
        )
        (ok (map get-poem-safe slice-ids))
      )
    )
  )
)

(define-private (get-poem-safe (poem-id uint))
  (default-to
    {
      title: "",
      content: u"",
      author: (var-get contract-owner),
      timestamp: u0,
      block-height: u0
    }
    (map-get? poems {poem-id: poem-id})
  )
)

(define-read-only (get-poem-count)
  (ok (var-get poem-counter))
)


(define-map poem-collaborations
  {poem-id: uint}
  {
    parent-poem-id: (optional uint),
    response-count: uint,
    chain-depth: uint
  }
)

(define-map poem-responses
  {parent-id: uint}
  {response-ids: (list 50 uint)}
)

(define-public (submit-response-poem 
  (title (string-ascii 100)) 
  (content (string-utf8 1000))
  (parent-poem-id uint))
  (let
    (
      (new-poem-id (+ (var-get poem-counter) u1))
      (current-block stacks-block-height)
      (timestamp (unwrap-panic (get-stacks-block-info? time current-block)))
      (parent-poem (unwrap! (map-get? poems {poem-id: parent-poem-id}) (err ERR_POEM_NOT_FOUND)))
      (parent-collab (default-to {parent-poem-id: none, response-count: u0, chain-depth: u0} 
                      (map-get? poem-collaborations {poem-id: parent-poem-id})))
    )
    (asserts! (is-valid-string title) (err ERR_INVALID_INPUT))
    (asserts! (is-valid-content content) (err ERR_INVALID_INPUT))
    (asserts! (not (is-eq (get author parent-poem) tx-sender)) (err ERR_SELF_REFERENCE))
    
    (map-set poems
      {poem-id: new-poem-id}
      {
        title: title,
        content: content,
        author: tx-sender,
        timestamp: timestamp,
        block-height: current-block
      }
    )
    
    (map-set poem-metadata
      {poem-id: new-poem-id}
      {likes: u0, views: u0, featured: false}
    )
    
    (map-set poem-collaborations
      {poem-id: new-poem-id}
      {
        parent-poem-id: (some parent-poem-id),
        response-count: u0,
        chain-depth: (+ (get chain-depth parent-collab) u1)
      }
    )
    
    (map-set poem-collaborations
      {poem-id: parent-poem-id}
      (merge parent-collab {response-count: (+ (get response-count parent-collab) u1)})
    )
    
    (let
      ((current-responses (default-to {response-ids: (list)} 
                          (map-get? poem-responses {parent-id: parent-poem-id})))
       (updated-responses (unwrap-panic (as-max-len? 
                          (append (get response-ids current-responses) new-poem-id) u50))))
      (map-set poem-responses
        {parent-id: parent-poem-id}
        {response-ids: updated-responses}
      )
    )
    
    (let
      ((current-poems (get poem-ids (get-author-poems tx-sender)))
       (updated-poems (unwrap-panic (as-max-len? (append current-poems new-poem-id) u100))))
      (map-set author-poems {author: tx-sender} {poem-ids: updated-poems})
    )
    
    (var-set poem-counter new-poem-id)
    (ok new-poem-id)
  )
)

(define-read-only (get-poem-collaboration (poem-id uint))
  (ok (map-get? poem-collaborations {poem-id: poem-id}))
)

(define-read-only (get-poem-responses (parent-id uint))
  (ok (default-to {response-ids: (list)} (map-get? poem-responses {parent-id: parent-id})))
)

(define-map collections
  {collection-id: uint}
  {
    name: (string-ascii 100),
    description: (string-utf8 500),
    creator: principal,
    timestamp: uint,
    poem-count: uint
  }
)

(define-map collection-poems
  {collection-id: uint}
  {poem-ids: (list 30 uint)}
)

(define-map author-collections
  {author: principal}
  {collection-ids: (list 20 uint)}
)

(define-public (create-collection (name (string-ascii 100)) (description (string-utf8 500)))
  (let
    (
      (new-collection-id (+ (var-get collection-counter) u1))
      (current-block stacks-block-height)
      (timestamp (unwrap-panic (get-stacks-block-info? time current-block)))
    )
    (asserts! (is-valid-string name) (err ERR_INVALID_INPUT))
    
    (map-set collections
      {collection-id: new-collection-id}
      {
        name: name,
        description: description,
        creator: tx-sender,
        timestamp: timestamp,
        poem-count: u0
      }
    )
    
    (map-set collection-poems
      {collection-id: new-collection-id}
      {poem-ids: (list)}
    )
    
    (let
      (
        (current-collections (default-to {collection-ids: (list)} 
                             (map-get? author-collections {author: tx-sender})))
        (updated-collections (unwrap! (as-max-len? 
                             (append (get collection-ids current-collections) new-collection-id) u20)
                             (err ERR_COLLECTION_LIMIT)))
      )
      (map-set author-collections
        {author: tx-sender}
        {collection-ids: updated-collections}
      )
    )
    
    (var-set collection-counter new-collection-id)
    (ok new-collection-id)
  )
)

(define-public (add-poem-to-collection (collection-id uint) (poem-id uint))
  (let
    (
      (collection (unwrap! (map-get? collections {collection-id: collection-id}) 
                  (err ERR_COLLECTION_NOT_FOUND)))
      (poem (unwrap! (map-get? poems {poem-id: poem-id}) (err ERR_POEM_NOT_FOUND)))
      (collection-poem-list (default-to {poem-ids: (list)} 
                            (map-get? collection-poems {collection-id: collection-id})))
    )
    (asserts! (is-eq (get creator collection) tx-sender) (err ERR_UNAUTHORIZED))
    (asserts! (is-none (index-of (get poem-ids collection-poem-list) poem-id)) 
             (err ERR_DUPLICATE_POEM_IN_COLLECTION))
    
    (let
      ((updated-poem-list (unwrap! (as-max-len? 
                          (append (get poem-ids collection-poem-list) poem-id) u30)
                          (err ERR_COLLECTION_LIMIT))))
      (map-set collection-poems
        {collection-id: collection-id}
        {poem-ids: updated-poem-list}
      )
      
      (map-set collections
        {collection-id: collection-id}
        (merge collection {poem-count: (+ (get poem-count collection) u1)})
      )
      (ok true)
    )
  )
)

(define-read-only (get-collection (collection-id uint))
  (ok (map-get? collections {collection-id: collection-id}))
)

(define-read-only (get-collection-poems (collection-id uint))
  (ok (default-to {poem-ids: (list)} (map-get? collection-poems {collection-id: collection-id})))
)

(define-read-only (get-author-collections (author principal))
  (ok (default-to {collection-ids: (list)} (map-get? author-collections {author: author})))
)

(define-read-only (get-total-collections)
  (ok (var-get collection-counter))
)


(define-constant ERR_INVALID_TIP_AMOUNT u109)

(define-map poem-tips
  {poem-id: uint}
  {
    total-tips: uint,
    tip-count: uint,
    top-tipper: (optional principal),
    top-tip-amount: uint
  }
)

(define-map author-earnings
  {author: principal}
  {total-earned: uint}
)

(define-public (tip-poem (poem-id uint) (amount uint))
  (let
    (
      (poem (unwrap! (map-get? poems {poem-id: poem-id}) (err ERR_POEM_NOT_FOUND)))
      (poem-author (get author poem))
      (current-tips (default-to 
        {total-tips: u0, tip-count: u0, top-tipper: none, top-tip-amount: u0}
        (map-get? poem-tips {poem-id: poem-id})))
      (current-earnings (default-to {total-earned: u0} 
        (map-get? author-earnings {author: poem-author})))
    )
    (asserts! (> amount u0) (err ERR_INVALID_TIP_AMOUNT))
    (asserts! (not (is-eq tx-sender poem-author)) (err ERR_SELF_REFERENCE))
    
    (try! (stx-transfer? amount tx-sender poem-author))
    
    (map-set poem-tips
      {poem-id: poem-id}
      {
        total-tips: (+ (get total-tips current-tips) amount),
        tip-count: (+ (get tip-count current-tips) u1),
        top-tipper: (if (> amount (get top-tip-amount current-tips)) 
                      (some tx-sender) 
                      (get top-tipper current-tips)),
        top-tip-amount: (if (> amount (get top-tip-amount current-tips)) 
                          amount 
                          (get top-tip-amount current-tips))
      }
    )
    
    (map-set author-earnings
      {author: poem-author}
      {total-earned: (+ (get total-earned current-earnings) amount)}
    )
    
    (ok amount)
  )
)

(define-read-only (get-poem-tips (poem-id uint))
  (ok (default-to {total-tips: u0, tip-count: u0, top-tipper: none, top-tip-amount: u0}
      (map-get? poem-tips {poem-id: poem-id})))
)

(define-read-only (get-author-earnings (author principal))
  (ok (default-to {total-earned: u0} (map-get? author-earnings {author: author})))
)