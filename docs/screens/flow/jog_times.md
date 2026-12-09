# Jog times between Mercer Flats' core places

Best route on the street navmesh at jog speed 3.6 m/s, seconds (`tools/jog_times.gd`, 180 chunks). Over 120 s is flagged with `!`. Fences, roofs and fire escapes are not in the navmesh, so these are street times.

| From \ to | Harborview Motor Inn | Marisol's Pawn & Loan | Wendell's | Suds 'n' Duds Laundromat | Carver Arms | Garage apartment | Big Nero's Pizza | GreenGenie Hydro | Lucky's Mart | Carver Cab Co. | Mercer Park |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Harborview Motor Inn |  | 83 | 47 | 73 | 78 | 94 | 118 | 141! | 125! | 174! | 104 |
| Marisol's Pawn & Loan | 82 |  | 72 | 131! | 85 | 62 | 91 | 101 | 143! | no route | 132! |
| Wendell's | 44 | 68 |  | 60 | 32 | 58 | 74 | 103 | 89 | 138! | 70 |
| Suds 'n' Duds Laundromat | 76 | 124! | 63 |  | 64 | 101 | 98 | 128! | 66 | 115 | 41 |
| Carver Arms | 77 | 78 | 32 | 67 |  | 37 | 44 | 73 | 70 | 111 | 57 |
| Garage apartment | 97 | 58 | 57 | 102 | 36 |  | 30 | 48 | 91 | 136! | 85 |
| Big Nero's Pizza | 123! | 88 | 77 | 97 | 44 | 30 |  | 40 | 69 | 106 | 69 |
| GreenGenie Hydro | 145! | 100 | 104 | 130! | 70 | 48 | 40 |  | 99 | 119 | 101 |
| Lucky's Mart | 127! | 154! | 92 | 66 | 73 | 100 | 71 | 105 |  | 53 | 22 |
| Carver Cab Co. | 177! | 193! | 141! | 113 | 111 | 139! | 107 | 126! | 54 |  | 71 |
| Mercer Park | 108 | 133! | 72 | 41 | 61 | 89 | 72 | 102 | 22 | 70 |  |

Corner to corner over two minutes (fine: the rule is per home): 
- Harborview Motor Inn to Lucky's Mart: 125 s
- Marisol's Pawn & Loan to Suds 'n' Duds Laundromat: 131 s
- Marisol's Pawn & Loan to Mercer Park: 132 s
- Big Nero's Pizza to Harborview Motor Inn: 123 s
- GreenGenie Hydro to Harborview Motor Inn: 145 s
- GreenGenie Hydro to Suds 'n' Duds Laundromat: 130 s
- Lucky's Mart to Marisol's Pawn & Loan: 154 s
- Carver Cab Co. to Harborview Motor Inn: 177 s
- Carver Cab Co. to Marisol's Pawn & Loan: 193 s
- Carver Cab Co. to Wendell's (over vacuum repair): 141 s
- Carver Cab Co. to Garage apartment, 1418 Dorsey: 139 s
- Carver Cab Co. to GreenGenie Hydro: 126 s

## Each home's loop

| Home | corner | store | supplier | job | front | fence |
| --- | --- | --- | --- | --- | --- | --- |
| Harborview Motor Inn | Mercer Park 104 | Lucky's Mart 125! | Wendell's 47 | Big Nero's Pizza 118 | Suds 'n' Duds Laundromat 73 | Marisol's Pawn & Loan 83 |
| Garage apartment | Mercer Park 85 | Lucky's Mart 91 | GreenGenie Hydro 48 | Big Nero's Pizza 30 | Suds 'n' Duds Laundromat 102 | Marisol's Pawn & Loan 58 |
| Carver Arms | Mercer Park 57 | Lucky's Mart 70 | Wendell's 32 | Big Nero's Pizza 44 | Suds 'n' Duds Laundromat 67 | Marisol's Pawn & Loan 78 |

Over two minutes in a home's loop: 
- Harborview Motor Inn to Lucky's Mart (store): 125 s
