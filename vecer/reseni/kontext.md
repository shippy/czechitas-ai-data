# Kontext DataCorp (tabulka zamestnanci_clean)

## Zaměstnanec (počet lidí, headcount)
Zaměstnanec = typ_uvazku IN ('Plný', 'Částečný'). Lidé na DPP NEJSOU zaměstnanci.

## Referenční datum
Všechny časové pojmy se vztahují k 2026-12-31 (nepoužívej CURRENT_DATE).

## Průměrný plat
AVG(plat) jen přes typ_uvazku = 'Plný' (bez částečných úvazků a bez DPP).
Sloupec plat je měsíční hrubá mzda v CZK.

## Seniorní zaměstnanec
Zaměstnanec (viz výše) s datum_nastupu <= DATE '2021-12-31' (aspoň 5 let ve firmě).
Název pozice ani věk nerozhodují.

## Top performer
hodnoceni_vykonu = 5 (škála 1–5; čtyřka je „dobrý“, ne top).
Počítá se přes všechny řádky tabulky, tedy VČETNĚ DPP.

## Roční mzdové náklady
SUM(plat) * 12 přes zaměstnance (Plný + Částečný, bez DPP).

## Nováček
Zaměstnanec (bez DPP) s datum_nastupu >= DATE '2025-01-01'.
