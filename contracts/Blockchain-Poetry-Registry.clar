(define-constant ERR_INVALID_POEM u100)
(define-constant ERR_POEM_NOT_FOUND u101)
(define-constant ERR_UNAUTHORIZED u102)
(define-constant ERR_INVALID_INPUT u103)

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
