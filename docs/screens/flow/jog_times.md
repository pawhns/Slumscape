# Jog times between Mercer Flats' core places

Best route on the street navmesh at jog speed 3.6 m/s, seconds (`tools/jog_times.gd`, 180 chunks). Over 120 s is flagged with `!`. Fences, roofs and fire escapes are not in the navmesh, so these are street times.

| From \ to | Harborview Motor Inn | Marisol's Pawn & Loan | Wendell's | Suds 'n' Duds Laundromat | Carver Arms | Garage apartment | Big Nero's Pizza | GreenGenie Hydro | Lucky's Mart | Carver Cab Co. | Mercer Park |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Harborview Motor Inn |  | 78 | 37 | 69 | 66 | 90 | 117 | 136! | 120 | 172! | 98 |
| Marisol's Pawn & Loan | 76 |  | 65 | 116 | 83 | 56 | 86 | 104 | 147! | 191! | 139! |
| Wendell's | 37 | 67 |  | 50 | 31 | 58 | 71 | 105 | 90 | 139! | 72 |
| Suds 'n' Duds Laundromat | 66 | 122! | 52 |  | 50 | 93 | 89 | 120! | 72 | 116 | 47 |
| Carver Arms | 69 | 79 | 29 | 50 |  | 43 | 47 | 78 | 68 | 112 | 53 |
| Garage apartment | 90 | 57 | 56 | 91 | 44 |  | 29 | 48 | 90 | 139! | 84 |
| Big Nero's Pizza | 113 | 86 | 72 | 89 | 48 | 30 |  | 40 | 79 | 111 | 74 |
| GreenGenie Hydro | 141! | 103 | 107 | 119 | 78 | 48 | 41 |  | 98 | 118 | 102 |
| Lucky's Mart | 121! | 147! | 91 | 72 | 67 | 94 | 69 | 97 |  | 53 | 22 |
| Carver Cab Co. | 170! | 189! | 141! | 119 | 113 | 137! | 106 | 121! | 54 |  | 70 |
| Mercer Park | 101 | 130! | 72 | 45 | 52 | 92 | 76 | 107 | 22 | 69 |  |

Corner to corner over two minutes (fine: the rule is per home): 
- Marisol's Pawn & Loan to Mercer Park: 139 s
- GreenGenie Hydro to Harborview Motor Inn: 141 s
- Lucky's Mart to Marisol's Pawn & Loan: 147 s
- Carver Cab Co. to Harborview Motor Inn: 170 s
- Carver Cab Co. to Marisol's Pawn & Loan: 189 s
- Carver Cab Co. to Wendell's (over vacuum repair): 141 s
- Carver Cab Co. to Garage apartment, 1418 Dorsey: 137 s
- Carver Cab Co. to GreenGenie Hydro: 121 s

## Each home's loop

| Home | corner | store | supplier | job | front | fence |
| --- | --- | --- | --- | --- | --- | --- |
| Harborview Motor Inn | Mercer Park 98 | Lucky's Mart 120 | Wendell's 37 | Big Nero's Pizza 117 | Suds 'n' Duds Laundromat 69 | Marisol's Pawn & Loan 78 |
| Garage apartment | Mercer Park 84 | Lucky's Mart 90 | GreenGenie Hydro 48 | Big Nero's Pizza 29 | Suds 'n' Duds Laundromat 91 | Marisol's Pawn & Loan 57 |
| Carver Arms | Mercer Park 53 | Lucky's Mart 68 | Wendell's 29 | Big Nero's Pizza 47 | Suds 'n' Duds Laundromat 50 | Marisol's Pawn & Loan 79 |

Over two minutes in a home's loop: none
