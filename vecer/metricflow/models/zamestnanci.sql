-- Jeden řádek = jedna osoba v evidenci (včetně DPP).
-- Jméno, e-mail a telefon sem schválně nepouštíme: k metrikám nejsou potřeba.
select
    employee_id,
    oddeleni,
    pozice,
    mesto,
    vzdelani,
    typ_uvazku,
    cast(datum_nastupu as date)  as datum_nastupu,
    cast(plat as integer)        as plat,
    cast(hodnoceni_vykonu as integer) as hodnoceni_vykonu,

    -- Definice 1: zaměstnanec = plný nebo částečný úvazek (DPP ne)
    typ_uvazku in ('Plný', 'Částečný') as je_zamestnanec
from {{ source('datacorp_csv', 'datacorp_clean') }}
