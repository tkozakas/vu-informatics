System.cmd("epmd", ["-daemon"])
Node.start(:primary@localhost, :shortnames)
Node.set_cookie(:tickets_test)
ExUnit.start()
