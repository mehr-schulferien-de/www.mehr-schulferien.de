defmodule MehrSchulferien.Migrations.MoveNrwSchoolsToTheirOwnCityTest do
  use MehrSchulferien.DataCase

  import MehrSchulferien.Factory
  import MehrSchulferien.MigrationHelpers

  alias MehrSchulferien.Locations.Location

  @migration require_migration!("move_nrw_schools_to_their_own_city")

  setup do
    country = insert(:country)
    nrw = insert(:federal_state, parent_location_id: country.id, slug: "nordrhein-westfalen")
    bayern = insert(:federal_state, parent_location_id: country.id, slug: "bayern")

    %{
      bayern: bayern,
      country: country,
      nrw: nrw,
      village: insert_city(bayern, "Münster", ["86692"]),
      city: insert_city(nrw, "Münster", ["48143", "48147"])
    }
  end

  defp insert_city(state, name, zips) do
    county = insert(:county, parent_location_id: state.id)
    city = insert(:city, parent_location_id: county.id, name: name)

    for zip <- zips do
      zip_code = insert(:zip_code, value: zip)
      insert(:zip_code_mapping, location_id: city.id, zip_code_id: zip_code.id)
    end

    city
  end

  defp insert_school(city, zip) do
    school = insert(:school, parent_location_id: city.id)
    insert(:address, school_location_id: school.id, zip_code: zip)
    school
  end

  defp city_id_of(school), do: Repo.get!(Location, school.id).parent_location_id

  test "moves a school to the NRW city its postal code belongs to", context do
    school = insert_school(context.village, "48143")

    run_migration(@migration)
    run_migration(@migration)

    assert city_id_of(school) == context.city.id
  end

  test "leaves schools alone that are in the right city", context do
    in_bavaria = insert_school(context.village, "86692")
    in_nrw = insert_school(context.city, "48147")

    run_migration(@migration)

    assert city_id_of(in_bavaria) == context.village.id
    assert city_id_of(in_nrw) == context.city.id
  end

  test "does not move a school to a city of another name or outside NRW", context do
    insert_city(context.nrw, "Telgte", ["48291"])
    other_state = insert(:federal_state, parent_location_id: context.country.id, slug: "hessen")
    insert_city(other_state, "Münster", ["64839"])

    other_name = insert_school(context.village, "48291")
    outside_nrw = insert_school(context.village, "64839")

    run_migration(@migration)

    assert city_id_of(other_name) == context.village.id
    assert city_id_of(outside_nrw) == context.village.id
  end

  test "does not guess between two NRW cities with the same postal code", context do
    insert_city(context.nrw, "Münster", ["48143"])
    school = insert_school(context.village, "48143")

    run_migration(@migration)

    assert city_id_of(school) == context.village.id
  end
end
