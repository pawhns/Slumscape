# Jog times between Mercer Flats' core places

Best route on the street navmesh at jog speed 3.6 m/s, seconds (`tools/jog_times.gd`, 180 chunks). Over 120 s is flagged with `!`. Fences, roofs and fire escapes are not in the navmesh, so these are street times.

| From \ to | Harborview Motor Inn | Marisol's Pawn & Loan | Wendell's | Suds 'n' Duds Laundromat | Carver Arms | Garage apartment | Big Nero's Pizza | GreenGenie Hydro | Lucky's Mart | Carver Cab Co. | Mercer Park |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Harborview Motor Inn |  | 86 | 47 | 76 | 78 | 96 | 118 | 143! | 124! | 180! | 103 |
| Marisol's Pawn & Loan | 84 |  | 67 | 130! | 76 | 58 | 85 | 99 | 143! | 185! | 134! |
| Wendell's | 44 | 68 |  | 60 | 34 | 58 | 76 | 103 | 92 | 140! | 71 |
| Suds 'n' Duds Laundromat | 73 | 131! | 64 |  | 66 | 101 | 100 | 130! | 66 | 117 | 40 |
| Carver Arms | 79 | 77 | 34 | 67 |  | 37 | 46 | 73 | 70 | 111 | 58 |
| Garage apartment | 96 | 57 | 57 | 102 | 38 |  | 28 | 48 | 92 | 133! | 87 |
| Big Nero's Pizza | 120 | 88 | 74 | 101 | 42 | 30 |  | 40 | 72 | 109 | 73 |
| GreenGenie Hydro | 145! | 100 | 104 | 131! | 72 | 48 | 41 |  | 98 | 122! | 105 |
| Lucky's Mart | 125! | 149! | 90 | 63 | 71 | 98 | 70 | 101 |  | 53 | 22 |
| Carver Cab Co. | 173! | 192! | 140! | 111 | 115 | 137! | 107 | 127! | 54 |  | 70 |
| Mercer Park | 104 | 135! | 71 | 41 | 64 | 88 | 71 | 101 | 22 | 69 |  |

Corner to corner over two minutes (fine: the rule is per home): 
- Harborview Motor Inn to Lucky's Mart: 124 s
- Marisol's Pawn & Loan to Suds 'n' Duds Laundromat: 130 s
- Marisol's Pawn & Loan to Mercer Park: 134 s
- GreenGenie Hydro to Harborview Motor Inn: 145 s
- GreenGenie Hydro to Suds 'n' Duds Laundromat: 131 s
- Lucky's Mart to Marisol's Pawn & Loan: 149 s
- Carver Cab Co. to Harborview Motor Inn: 173 s
- Carver Cab Co. to Marisol's Pawn & Loan: 192 s
- Carver Cab Co. to Wendell's (over vacuum repair): 140 s
- Carver Cab Co. to Garage apartment, 1418 Dorsey: 137 s
- Carver Cab Co. to GreenGenie Hydro: 127 s

## Each home's loop

| Home | corner | store | supplier | job | front | fence |
| --- | --- | --- | --- | --- | --- | --- |
| Harborview Motor Inn | Mercer Park 103 | Lucky's Mart 124! | Wendell's 47 | Big Nero's Pizza 118 | Suds 'n' Duds Laundromat 76 | Marisol's Pawn & Loan 86 |
| Garage apartment | Mercer Park 87 | Lucky's Mart 92 | GreenGenie Hydro 48 | Big Nero's Pizza 28 | Suds 'n' Duds Laundromat 102 | Marisol's Pawn & Loan 57 |
| Carver Arms | Mercer Park 58 | Lucky's Mart 70 | Wendell's 34 | Big Nero's Pizza 46 | Suds 'n' Duds Laundromat 67 | Marisol's Pawn & Loan 77 |

Over two minutes in a home's loop: 
- Harborview Motor Inn to Lucky's Mart (store): 124 s
