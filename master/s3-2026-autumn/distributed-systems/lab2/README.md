# Lab 2: ticket sales

Requirements: Elixir 1.14+ (Erlang/OTP 25+), Java for the TLA+ checker. Run the commands in `lab2/`.

## Tests

```sh
mix test
```

Runs a unit test and distributed tests (they start 3 extra BEAM nodes).

## Demo

```sh
mix run demo.exs
```

Starts 3 nodes for each step. Steps 1 to 5 show the five properties checked by TLC, steps 6 and 7 a crashed node and a restarted server. Each step prints its goal, setup, actions, result and expected outcome, then `PASS` or `FAIL`.

## Try it by hand

```sh
mix compile
# terminals 1, 2 and 3
iex --sname a --cookie demo -S mix
iex --sname b --cookie demo -S mix
iex --sname c --cookie demo -S mix
# terminal 1
iex(a@host)> Node.connect(:b@host)
iex(a@host)> Node.connect(:c@host)
iex(a@host)> Tickets.open(2)
iex(a@host)> Tickets.buy()    # {:ok, 1}
# terminal 2
iex(b@host)> Tickets.buy()    # {:ok, 2}
# terminal 3
iex(c@host)> Tickets.buy()    # :sold_out
iex(c@host)> Tickets.sold()   # 2
```

## Model checking

Needs tla2tools.jar from https://github.com/tlaplus/tlaplus/releases

```sh
cd spec
java -jar tla2tools.jar -workers auto -deadlock TicketSales.tla
```

Prints "No error has been found".
