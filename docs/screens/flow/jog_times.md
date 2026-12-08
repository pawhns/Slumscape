# Jog times between Mercer Flats' core places

Best route on the street navmesh at jog speed 3.6 m/s, seconds (`tools/jog_times.gd`, 180 chunks). Over 120 s is flagged with `!`. Fences, roofs and fire escapes are not in the navmesh, so these are street times.

| From \ to | Harborview Motor Inn | Marisol's Pawn & Loan | Suds 'n' Duds Laundromat | Carver Arms | Garage apartment | Big Nero's Pizza | GreenGenie Hydro | Lucky's Mart | Wendell's | Carver Cab Co. | Mercer Park |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Harborview Motor Inn |  | 86 | 71 | 79 | 96 | 120! | 141! | 124! | 168! | 171! | 102 |
| Marisol's Pawn & Loan | 84 |  | 119 | 78 | 57 | 84 | 98 | 137! | 113 | 183! | 132! |
| Suds 'n' Duds Laundromat | 67 | 123! |  | 56 | 90 | 89 | 136! | 71 | 139! | 115 | 45 |
| Carver Arms | 79 | 80 | 55 |  | 37 | 42 | 82 | 66 | 85 | 112 | 60 |
| Garage apartment | 103 | 57 | 90 | 37 |  | 28 | 48 | 91 | 64 | 134! | 85 |
| Big Nero's Pizza | 119 | 87 | 89 | 42 | 30 |  | 40 | 69 | 43 | 111 | 73 |
| GreenGenie Hydro | 143! | 104 | 119 | 72 | 48 | 42 |  | 101 | 15 | 123! | 106 |
| Lucky's Mart | 123! | 147! | 67 | 71 | 95 | 70 | 97 |  | 97 | 52 | 22 |
| Wendell's | 157! | 123! | 129! | 88 | 65 | 48 | 15 | 100 |  | 115 | 107 |
| Carver Cab Co. | 168! | 182! | 112 | 106 | 130! | 103 | 114 | 47 | 113 |  | 67 |
| Mercer Park | 102 | 138! | 46 | 61 | 85 | 71 | 101 | 22 | 105 | 68 |  |

Corner to corner over two minutes (fine: the rule is per home): 
- Harborview Motor Inn to Lucky's Mart: 124 s
- Harborview Motor Inn to Wendell's (over vacuum repair): 168 s
- Marisol's Pawn & Loan to Mercer Park: 132 s
- Suds 'n' Duds Laundromat to Wendell's (over vacuum repair): 139 s
- GreenGenie Hydro to Harborview Motor Inn: 143 s
- Lucky's Mart to Marisol's Pawn & Loan: 147 s
- Carver Cab Co. to Harborview Motor Inn: 168 s
- Carver Cab Co. to Marisol's Pawn & Loan: 182 s
- Carver Cab Co. to Garage apartment, 1418 Dorsey: 130 s

## Each home's loop

| Home | corner | store | supplier | job | front | fence |
| --- | --- | --- | --- | --- | --- | --- |
| Harborview Motor Inn | Mercer Park 102 | Lucky's Mart 124! | GreenGenie Hydro 141! | Big Nero's Pizza 120! | Suds 'n' Duds Laundromat 71 | Marisol's Pawn & Loan 86 |
| Garage apartment | Mercer Park 85 | Lucky's Mart 91 | GreenGenie Hydro 48 | Big Nero's Pizza 28 | Suds 'n' Duds Laundromat 90 | Marisol's Pawn & Loan 57 |
| Carver Arms | Mercer Park 60 | Lucky's Mart 66 | GreenGenie Hydro 82 | Big Nero's Pizza 42 | Suds 'n' Duds Laundromat 55 | Marisol's Pawn & Loan 80 |

Over two minutes in a home's loop: 
- Harborview Motor Inn to Lucky's Mart (store): 124 s
- Harborview Motor Inn to GreenGenie Hydro (supplier): 141 s
- Harborview Motor Inn to Big Nero's Pizza (job): 120 s
