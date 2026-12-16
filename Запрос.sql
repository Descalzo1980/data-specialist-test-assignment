-- PostgreSQL: последнее неудалённое дело по каждому ИНН из SPIS_INN
WITH requested_inn AS (
    SELECT DISTINCT inn
    FROM spis_inn
),
person_inn AS (
    -- Российские организации
    SELECT ul.inn, ee.id_entity
    FROM wt_ul AS ul
    JOIN wt_entity_egrn AS ee
        ON ee.id = ul.entity_egrn_id

    UNION ALL

    -- Иностранные организации
    SELECT io.inn, io.id_entity
    FROM wt_io AS io

    UNION ALL

    -- Физические лица
    SELECT fl.inn, fl.id_entity
    FROM wt_fl AS fl
),
ranked_cases AS (
    SELECT
        ri.inn,
        df.tax_unit_code,
        df.state,
        df.id,
        vfs.name,
        ROW_NUMBER() OVER (
            PARTITION BY ri.inn
            ORDER BY df.id DESC
        ) AS rn
    FROM requested_inn AS ri
    JOIN person_inn AS pi
        ON pi.inn = ri.inn
    JOIN taxpayer AS tp
        ON tp.egrn_tp_id = pi.id_entity
    JOIN debtor_file AS df
        ON df.taxpayer_id = tp.id
    LEFT JOIN v_file_state AS vfs
        ON vfs.id = df.state
    WHERE df.drop_date IS NULL
)
SELECT
    inn,
    tax_unit_code,
    state,
    id,
    name
FROM ranked_cases
WHERE rn = 1
ORDER BY inn;
