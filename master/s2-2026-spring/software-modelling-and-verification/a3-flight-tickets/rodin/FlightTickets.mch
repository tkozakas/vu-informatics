MACHINE FlightTickets

SETS
    CITIES; FLIGHTS; DATES

ABSTRACT_CONSTANTS
    dep, dest, seats, schedule, price

PROPERTIES
    dep      : FLIGHTS --> CITIES &
    dest     : FLIGHTS --> CITIES &
    !f.(f : FLIGHTS => dep(f) /= dest(f)) &
    seats    : FLIGHTS --> NATURAL1 &
    schedule : FLIGHTS <-> DATES &
    price    : schedule --> NATURAL

VARIABLES
    available

INVARIANT
    available : schedule --> NATURAL &
    !(f,d).(f|->d : schedule => available(f|->d) <= seats(f))

INITIALISATION
    available := %(f,d).(f|->d : schedule | seats(f))

OPERATIONS

    book(f, d, n) =
        PRE
            f|->d : schedule &
            n     : NATURAL1 &
            n <= available(f|->d)
        THEN
            available(f|->d) := available(f|->d) - n
        END;

    cancel(f, d, n) =
        PRE
            f|->d : schedule &
            n     : NATURAL1 &
            available(f|->d) + n <= seats(f)
        THEN
            available(f|->d) := available(f|->d) + n
        END;

    book_connecting(c1, c3, d, max_total) =
        PRE
            c1 : CITIES & c3 : CITIES &
            c1 /= c3 &
            d  : DATES &
            max_total : NATURAL
        THEN
            ANY c2, f1, f2 WHERE
                c2 : CITIES & c2 /= c1 & c2 /= c3 &
                f1 : FLIGHTS & f2 : FLIGHTS & f1 /= f2 &
                dep(f1) = c1 & dest(f1) = c2 &
                dep(f2) = c2 & dest(f2) = c3 &
                f1|->d : schedule & f2|->d : schedule &
                available(f1|->d) >= 1 &
                available(f2|->d) >= 1 &
                price(f1|->d) + price(f2|->d) <= max_total
            THEN
                available := available <+ {
                    f1|->d |-> available(f1|->d) - 1,
                    f2|->d |-> available(f2|->d) - 1
                }
            END
        END

END
