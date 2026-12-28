defmodule MehrSchulferienWeb.VacationHelpersTest do
  use ExUnit.Case, async: true

  alias MehrSchulferienWeb.VacationHelpers

  describe "dynamic_vacation_description/5" do
    # Shown as the snippet in search results, so the grammar is on display
    @period %{starts_on: ~D[2026-10-05], ends_on: ~D[2026-10-16]}

    defp description(today) do
      VacationHelpers.dynamic_vacation_description(
        "Herbstferien",
        "2026",
        "Rheinland-Pfalz",
        @period,
        today
      )
    end

    test "counts several days down to the start" do
      assert description(~D[2026-09-30]) =~ "Nur noch 5 Tage bis zu den Herbstferien!"
    end

    test "uses the singular on the day before the start" do
      assert description(~D[2026-10-04]) =~ "Nur noch 1 Tag bis zu den Herbstferien!"
    end

    test "counts the remaining days while the vacation runs" do
      assert description(~D[2026-10-10]) =~ "laufen noch 6 Tage!"
    end

    test "uses the singular on the second to last day" do
      assert description(~D[2026-10-15]) =~ "laufen noch 1 Tag!"
    end

    test "says that the vacation ends today instead of counting zero days" do
      text = description(~D[2026-10-16])

      assert text =~ "Herbstferien 2026 in Rheinland-Pfalz enden heute"
      refute text =~ "0 Tage"
      refute text =~ "Bis 16."
    end
  end
end
