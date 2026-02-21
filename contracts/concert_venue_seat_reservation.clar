;; title: concert_venue_seat_reservation
;; version: 1.0.0
;; summary: Smart contract for Concert Venue Seat Reservation

(define-constant ERR-SEAT-TAKEN u401)
(define-constant ERR-SEAT-NOT-FOUND u402)
(define-constant ERR-NOT-AUTHORIZED u403)
(define-constant ERR-INVALID-CONCERT u404)
(define-constant ERR-RESERVATION-EXPIRED u405)

(define-data-var concert-counter uint u0)
(define-data-var total-reservations uint u0)

(define-map concerts
  { concert-id: uint }
  { venue-name: (string-ascii 64), artist: (string-ascii 64), total-seats: uint, event-block: uint }
)

(define-map seats
  { concert-id: uint, seat-number: uint }
  { owner: principal, reserved-at: uint }
)

(define-map reservations
  { reservation-id: uint }
  { concert-id: uint, seat-number: uint, customer: principal, reserved-at: uint }
)

(define-public (create-concert (venue-name (string-ascii 64)) (artist (string-ascii 64)) (total-seats uint))
  (let ((concert-id (var-get concert-counter)))
    (map-set concerts
      { concert-id: concert-id }
      { venue-name: venue-name, artist: artist, total-seats: total-seats, event-block: burn-block-height }
    )
    (var-set concert-counter (+ concert-id u1))
    (ok concert-id)
  )
)

(define-public (reserve-seat (concert-id uint) (seat-number uint))
  (let ((concert (map-get? concerts { concert-id: concert-id }))
        (existing-seat (map-get? seats { concert-id: concert-id, seat-number: seat-number })))
    (if (is-none concert)
      (err ERR-INVALID-CONCERT)
      (if (is-some existing-seat)
        (err ERR-SEAT-TAKEN)
        (let ((reservation-id (var-get total-reservations)))
          (map-set seats
            { concert-id: concert-id, seat-number: seat-number }
            { owner: tx-sender, reserved-at: burn-block-height }
          )
          (map-set reservations
            { reservation-id: reservation-id }
            { concert-id: concert-id, seat-number: seat-number, customer: tx-sender, reserved-at: burn-block-height }
          )
          (var-set total-reservations (+ reservation-id u1))
          (ok reservation-id)
        )
      )
    )
  )
)

(define-public (cancel-reservation (concert-id uint) (seat-number uint))
  (match (map-get? seats { concert-id: concert-id, seat-number: seat-number })
    seat-data
      (if (not (is-eq (get owner seat-data) tx-sender))
        (err ERR-NOT-AUTHORIZED)
        (begin
          (map-delete seats { concert-id: concert-id, seat-number: seat-number })
          (ok true)
        )
      )
    (err ERR-SEAT-NOT-FOUND)
  )
)

(define-public (transfer-seat (concert-id uint) (seat-number uint) (new-owner principal))
  (match (map-get? seats { concert-id: concert-id, seat-number: seat-number })
    seat-data
      (if (not (is-eq (get owner seat-data) tx-sender))
        (err ERR-NOT-AUTHORIZED)
        (begin
          (map-set seats
            { concert-id: concert-id, seat-number: seat-number }
            { owner: new-owner, reserved-at: burn-block-height }
          )
          (ok true)
        )
      )
    (err ERR-SEAT-NOT-FOUND)
  )
)

(define-read-only (get-concert-details (concert-id uint))
  (map-get? concerts { concert-id: concert-id })
)

(define-read-only (is-seat-available (concert-id uint) (seat-number uint))
  (is-none (map-get? seats { concert-id: concert-id, seat-number: seat-number }))
)

(define-read-only (get-seat-owner (concert-id uint) (seat-number uint))
  (match (map-get? seats { concert-id: concert-id, seat-number: seat-number })
    seat-data (some (get owner seat-data))
    none
  )
)
