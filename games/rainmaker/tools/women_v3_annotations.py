# eth age tier, 8 per image, 5 images per city (art pack v3), read face by face
A = {
"delhi": """punjabi 22 1|punjabi 22 1|kashmiri 23 1|kashmiri 22 1|himachali 21 1|northeast 22 1|bengali 23 1|expat 23 1
punjabi 24 1|delhi 24 1|delhi 25 2|kashmiri 25 1|punjabi 24 2|northeast 24 2|bengali 25 1|expat 26 1
punjabi 28 2|delhi 27 1|delhi 27 1|kashmiri 28 2|himachali 29 2|northeast 28 2|bengali 27 3|expat 29 3
punjabi 32 3|delhi 30 3|delhi 31 2|kashmiri 30 3|himachali 31 2|northeast 31 3|bengali 30 3|expat 31 2
punjabi 40 2|delhi 42 3|punjabi 41 3|kashmiri 39 3|himachali 41 2|northeast 40 2|bengali 40 3|expat 43 2""",
"mumbai": """marathi 21 1|gujarati 21 1|parsi 22 1|sindhi 21 1|goan 22 1|goan 21 1|bengali 22 1|tamil 21 1
marathi 24 1|sindhi 25 2|parsi 26 1|gujarati 25 2|goan 25 1|sindhi 24 2|bengali 24 1|tamil 24 1
marathi 28 1|gujarati 28 2|parsi 27 2|sindhi 27 2|goan 28 1|parsi 29 1|bengali 28 2|expat 28 2
marathi 30 3|parsi 32 2|parsi 31 3|sindhi 31 2|goan 29 3|sindhi 31 3|bengali 31 3|expat 32 2
marathi 38 2|parsi 44 2|sindhi 41 3|gujarati 42 2|goan 37 3|sindhi 42 2|marathi 42 2|tamil 41 2""",
"bengaluru": """kannada 21 1|kodava 22 1|tamil 21 1|telugu 22 1|malayali 22 1|konkani 21 1|northeast 21 1|delhi 22 2
kannada 24 1|tamil 24 1|telugu 24 1|malayali 25 1|kodava 25 2|konkani 25 2|northeast 24 1|delhi 25 2
kannada 28 1|kodava 28 2|tamil 28 2|telugu 27 3|malayali 28 1|konkani 27 1|northeast 27 2|delhi 28 2
kannada 32 2|tamil 32 2|kodava 30 2|konkani 30 2|telugu 32 2|malayali 31 3|northeast 31 2|delhi 31 3
kannada 40 2|kodava 41 2|tamil 38 3|telugu 42 2|malayali 40 1|konkani 42 2|northeast 38 3|delhi 43 2""",
"sanfrancisco": """white 21 1|chinese 21 1|korean 20 1|japanese 21 1|indian_am 21 1|latina 21 1|black 21 1|persian 22 1
white 24 1|chinese 25 2|korean 25 1|japanese 26 2|indian_am 25 2|latina 25 1|black 24 2|mixed 25 2
white 28 1|chinese 28 2|korean 27 1|indian_am 29 2|latina 29 2|black 28 2|persian 28 2|mixed 29 3
white 32 2|chinese 31 3|japanese 31 2|indian_am 31 3|latina 33 2|black 31 3|persian 32 3|mixed 31 3
white 42 2|chinese 40 3|korean 41 2|japanese 43 3|latina 40 2|black 43 2|persian 38 3|mixed 42 2""",
"losangeles": """latina 20 1|white 20 1|black 21 1|korean 21 1|filipina 21 1|armenian 21 1|persian 21 1|mixed 21 1
latina 25 1|white 26 1|black 24 2|korean 25 2|filipina 25 1|armenian 25 2|persian 25 2|mixed 25 2
latina 29 1|white 28 2|black 28 2|korean 27 1|filipina 28 2|armenian 29 2|persian 29 2|mixed 28 3
latina 32 3|white 32 3|black 32 3|korean 31 2|filipina 31 2|armenian 32 3|persian 32 3|mixed 31 2
latina 40 3|white 44 2|black 42 3|korean 45 2|filipina 40 2|armenian 43 2|persian 42 3|mixed 44 2""",
"newyork": """italian 21 1|irish 20 1|jewish 21 1|black 21 2|puertorican 21 1|dominican 21 2|chinese 21 1|slavic 21 2
italian 25 1|irish 24 1|jewish 25 2|black 25 2|puertorican 25 1|dominican 25 2|chinese 24 1|mixed 25 2
italian 28 1|jewish 27 1|black 28 2|puertorican 28 2|dominican 29 3|chinese 27 1|slavic 28 2|mixed 29 2
irish 31 2|jewish 31 2|black 31 3|puertorican 31 3|dominican 32 3|chinese 31 3|slavic 32 3|mixed 32 3
italian 43 2|irish 40 2|jewish 43 2|black 43 3|puertorican 40 3|chinese 41 3|slavic 44 3|dominican 42 2""",
"london": """english 20 1|scottish 21 1|irish 21 1|british_indian 21 1|british_pakistani 21 1|black_uk 21 1|polish 21 1|french 22 1
english 24 1|scottish 24 1|irish 26 1|british_indian 25 2|british_pakistani 24 1|black_uk 23 1|italian 25 2|mixed 26 2
english 27 1|scottish 27 1|british_indian 29 2|british_pakistani 28 2|black_uk 28 2|polish 29 1|french 28 3|mixed 29 2
english 32 2|scottish 32 2|british_indian 31 3|british_pakistani 31 3|black_uk 32 2|polish 31 2|italian 33 2|mixed 33 2
english 42 2|scottish 44 2|irish 41 2|british_indian 42 2|black_uk 44 2|black_uk 45 3|french 43 3|mixed 42 2""",
"melbourne": """anglo 20 1|greek 21 1|italian 21 1|chinese 20 1|vietnamese 21 1|indian 21 1|lebanese 21 1|mixed 21 1
anglo 25 1|greek 26 1|italian 26 2|chinese 24 1|vietnamese 25 2|indian 24 1|lebanese 25 1|mixed 25 2
anglo 28 1|greek 28 1|italian 29 3|chinese 28 2|vietnamese 28 1|indian 28 2|lebanese 29 2|mixed 28 2
anglo 32 2|greek 31 2|italian 33 2|chinese 31 2|vietnamese 31 2|indian 33 2|lebanese 32 3|mixed 32 1
anglo 43 2|greek 42 2|italian 42 2|chinese 40 3|vietnamese 39 2|indian 42 2|lebanese 43 2|mixed 41 2""",
}
FILES = {"delhi": "delhi", "mumbai": "mumbai", "bengaluru": "bengaluru", "sanfrancisco": "san_francisco",
         "losangeles": "los_angeles", "newyork": "new_york", "london": "london", "melbourne": "melbourne"}
