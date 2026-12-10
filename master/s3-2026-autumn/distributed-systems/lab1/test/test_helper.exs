System.cmd("epmd", ["-daemon"])
Node.start(:primary@localhost, :shortnames)
Node.set_cookie(:counter_test)
ExUnit.start()
