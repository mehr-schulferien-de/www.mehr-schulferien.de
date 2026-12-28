defmodule MehrSchulferien.Repo.Migrations.MoveNrwSchoolsToTheirOwnCity do
  use Ecto.Migration

  # The import of the NRW schools looked cities up by name alone, so the schools
  # of Münster (Westfalen) landed in Münster (Bayern) and show Bavaria's
  # holidays. A school moves when the postal code of its address belongs to a
  # city of the same name in NRW and not to the city it is in. A postal code
  # that fits more than one such city proves nothing, so that school stays.

  def up do
    execute("""
    WITH cities AS (
      SELECT city.id, city.name, state.id AS state_id, state.slug AS state_slug
      FROM locations city
      JOIN locations county ON county.id = city.parent_location_id
      JOIN locations state ON state.id = county.parent_location_id
      WHERE city.is_city AND state.is_federal_state
    ),
    city_zips AS (
      SELECT mapping.location_id AS city_id, zip.value AS zip
      FROM zip_code_mappings mapping
      JOIN zip_codes zip ON zip.id = mapping.zip_code_id
    ),
    moves AS (
      SELECT school.id AS school_id, min(target.id) AS city_id
      FROM locations school
      JOIN addresses address ON address.school_location_id = school.id
      JOIN cities current ON current.id = school.parent_location_id
      JOIN cities target
        ON target.name = current.name AND target.state_id <> current.state_id
      JOIN city_zips ON city_zips.city_id = target.id AND city_zips.zip = address.zip_code
      WHERE school.is_school
        AND target.state_slug = 'nordrhein-westfalen'
        AND NOT EXISTS (
          SELECT 1 FROM city_zips own
          WHERE own.city_id = current.id AND own.zip = address.zip_code
        )
      GROUP BY school.id
      HAVING count(DISTINCT target.id) = 1
    )
    UPDATE locations school
    SET parent_location_id = moves.city_id, updated_at = now() AT TIME ZONE 'utc'
    FROM moves
    WHERE school.id = moves.school_id
    """)
  end

  # Moving the schools back would only bring the wrong holidays back.
  def down, do: :ok
end
