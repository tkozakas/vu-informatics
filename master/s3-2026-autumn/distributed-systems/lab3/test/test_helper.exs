System.cmd("epmd", ["-daemon"])
Node.start(:primary@localhost, :shortnames)
Node.set_cookie(:tickets_test)

Application.put_env(
  :tickets,
  :data_dir,
  Path.join(System.tmp_dir!(), "tickets_primary_#{System.unique_integer([:positive])}")
)

ExUnit.start()
