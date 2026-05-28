MACHINE Library

SETS
    BOOKS; READERS

ABSTRACT_CONSTANTS
    max_loans

PROPERTIES
    max_loans : NATURAL1 &
    max_loans = 2

VARIABLES
    copies,
    loans,
    waitlist

INVARIANT
    copies   : BOOKS --> NATURAL &
    loans    : READERS <-> BOOKS &
    waitlist : BOOKS <-> READERS &
    /* laukimo sąrašai egzistuoja tik knygoms su keliais egzemplioriais */
    !(b,r).(b|->r : waitlist => copies(b) >= 2) &
    /* nė vienas skaitytojas neviršija skolinimosi ribos */
    !r.(r : READERS => card(loans[{r}]) <= max_loans) &
    /* paskutinis bet kurios knygos egzempliorius lieka bibliotekoje */
    !b.(b : BOOKS & loans~[{b}] /= {} => card(loans~[{b}]) < copies(b))

INITIALISATION
    copies   := BOOKS * {0} ||
    loans    := {} ||
    waitlist := {}

OPERATIONS

    /* pridėti k egzempliorių knygos b */
    add_copies(b, k) =
        PRE
            b : BOOKS &                                  /* b yra tikra knyga */
            k : NATURAL1 &                               /* k >= 1 (negalima pridėti 0) */
            k <= 3                                       /* k apribota dėl ProB modelio tikrinimo */
        THEN
            copies(b) := copies(b) + k                   /* padidinti egzempliorių skaičių */
        END;

    /* paskolinti knygą b skaitytojui r */
    loan_book(r, b) =
        PRE
            r : READERS &                                /* r yra tikras skaitytojas */
            b : BOOKS &                                  /* b yra tikra knyga */
            copies(b) >= 2 &                             /* knyga turi bent 2 egzempliorius */
            r|->b /: loans &                             /* skaitytojas jos dar neturi */
            card(loans[{r}]) < max_loans &               /* skaitytojas neviršija skolinimosi ribos */
            card(loans~[{b}]) < copies(b) - 1 &          /* bent vienas egzempliorius lieka bibliotekoje */
            (waitlist[{b}] = {} or r : waitlist[{b}])    /* laukimo sąrašas tuščias arba r jame yra */
        THEN
            loans    := loans \/ {r|->b} ||              /* įrašyti paskolą */
            waitlist := waitlist - {b|->r}               /* pašalinti r iš laukimo sąrašo, jei buvo */
        END;

    /* grąžinti knygą b, kurią turi skaitytojas r */
    return_book(r, b) =
        PRE
            r|->b : loans                                /* skaitytojas iš tiesų turi šią knygą */
        THEN
            loans := loans - {r|->b}                     /* pašalinti paskolos įrašą */
        END;

    /* įrašyti skaitytoją r į knygos b laukimo sąrašą */
    add_to_waitlist(r, b) =
        PRE
            r : READERS &                                /* r yra tikras skaitytojas */
            b : BOOKS &                                  /* b yra tikra knyga */
            copies(b) >= 2 &                             /* knyga turi bent 2 egzempliorius */
            card(loans~[{b}]) = copies(b) - 1 &          /* knyga šiuo metu nepasiekiama (likęs tik paskutinis egzempliorius) */
            b|->r /: waitlist                            /* r dar nelaukia šios knygos */
        THEN
            waitlist := waitlist \/ {b|->r}              /* pridėti r į laukimo sąrašą */
        END

END
