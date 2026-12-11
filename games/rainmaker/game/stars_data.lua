-- Art pack v5 film superstars (owner's brief, 11 Dec 2026): 48 actresses (16 Indian, 32 global) and
-- 22 actors, cut by tools/art_stars_v5.py into star_f_NN / star_m_NN. Read face by face: background,
-- apparent age (they came out older than the prompt asked), and the sheet row (1 = established
-- superstar, 2 = younger and rising). Stage names are invented; none is a real star's.
-- pull = drawing power 0-100; fee = what she or he asks for a lead role, in lakh (100 = Rs 1 Cr).
-- Home city: Hindi film in Mumbai, South Indian film in Bengaluru (the game has no Chennai or Hyderabad),
-- Hollywood in Los Angeles or New York, Europe in London, East Asian stars working out of LA and San
-- Francisco, the rest where their careers are based.
return {
	actresses = {
		-- Hindi film
		{ "Rhea Ashford-Mehra", "british_indian", 46, 1, "mumbai", 90, 2200 },
		{ "Malvika Shenoy", "konkani", 40, 1, "mumbai", 93, 2500 },
		{ "Inaya Kaul", "kashmiri", 34, 1, "mumbai", 92, 2300 },
		{ "Mehr Sandhu", "punjabi", 30, 1, "mumbai", 86, 1500 },
		{ "Gauri Deshmane", "marathi", 38, 2, "mumbai", 74, 600 },
		{ "Tanvi Lalwani", "sindhi", 30, 2, "mumbai", 78, 700 },
		{ "Devika Negi", "himachali", 35, 2, "mumbai", 72, 500 },
		{ "Ishani Basu", "bengali", 29, 2, "mumbai", 70, 400 },
		-- South Indian film
		{ "Sreeja Panicker", "malayali", 48, 1, "bengaluru", 91, 1800 },
		{ "Ilakkiya Senthil", "tamil", 42, 1, "bengaluru", 89, 1600 },
		{ "Harini Kotla", "telugu", 30, 1, "bengaluru", 88, 1500 },
		{ "Kaveri Bopanna", "kodava", 32, 1, "bengaluru", 90, 1700 },
		{ "Thamarai Ravi", "tamil", 30, 2, "bengaluru", 80, 700 },
		{ "Pratheeksha Alva", "konkani", 29, 2, "bengaluru", 73, 450 },
		{ "Anagha Varghese", "malayali", 27, 2, "bengaluru", 71, 350 },
		{ "Sahithi Reddy", "telugu", 27, 2, "bengaluru", 76, 500 },
		-- America
		{ "Marisela Peralta", "dominican", 44, 1, "losangeles", 88, 1600 },
		{ "Caroline Whitlock", "white", 42, 1, "newyork", 92, 2400 },
		{ "Daniela Ferrer", "latina", 34, 1, "losangeles", 89, 1900 },
		{ "Juniper Hayes", "mixed", 31, 1, "losangeles", 94, 2600 },
		{ "Brooke Callahan", "white", 28, 2, "losangeles", 79, 800 },
		{ "Ximena Robles", "latina", 27, 2, "losangeles", 75, 600 },
		{ "Nia Holloway", "black", 26, 2, "newyork", 77, 650 },
		{ "Hana Seo", "korean", 30, 2, "losangeles", 72, 500 },
		-- Britain, Ireland and Europe
		{ "Mathilde Garnier", "french", 45, 1, "london", 86, 1300 },
		{ "Ines Valcarcel", "latina", 40, 1, "london", 87, 1400 },
		{ "Linnea Sjoberg", "expat", 36, 1, "london", 85, 1200 },
		{ "Niamh Carrick", "irish", 30, 1, "london", 90, 1800 },
		{ "Imogen Ashby", "english", 30, 2, "london", 78, 700 },
		{ "Valentina Hale", "latina", 30, 2, "london", 74, 550 },
		{ "Adaeze Morrow", "black_uk", 29, 2, "london", 76, 600 },
		{ "Allegra Conti", "italian", 28, 2, "london", 73, 500 },
		-- East and Southeast Asia
		{ "Kang Mi-rae", "korean", 52, 1, "losangeles", 88, 1500 },
		{ "Lin Xiaowen", "chinese", 36, 1, "sanfrancisco", 90, 1800 },
		{ "Seo Ha-eun", "korean", 33, 1, "losangeles", 93, 2200 },
		{ "Aoi Morikawa", "japanese", 29, 1, "losangeles", 86, 1300 },
		{ "Yoon Da-bin", "korean", 29, 2, "losangeles", 80, 750 },
		{ "Su Qingyi", "chinese", 27, 2, "sanfrancisco", 77, 600 },
		{ "Gulnar Ablet", "chinese", 30, 2, "london", 74, 500 },
		{ "Nalinthip Srisuk", "expat", 26, 2, "losangeles", 72, 450 },
		-- the rest of the world
		{ "Talia Barak", "jewish", 45, 1, "losangeles", 87, 1500 },
		{ "Kirsten Wade", "anglo", 42, 1, "melbourne", 89, 1700 },
		{ "Zarnish Qureshi", "british_pakistani", 36, 1, "london", 88, 1200 },
		{ "Defne Arslan", "expat", 32, 1, "london", 85, 1000 },
		{ "Renata Olvera", "latina", 30, 2, "losangeles", 76, 600 },
		{ "Luana Prado", "latina", 32, 2, "newyork", 75, 550 },
		{ "Ifeoma Adebayo", "black_uk", 26, 2, "london", 74, 450 },
		{ "Mahnoor Siddiqui", "british_pakistani", 27, 2, "london", 79, 500 },
		-- art pack v6 (owner, 11 Dec): 32 young actresses, 19-24 by their faces (star_f_49..80). A mix of
		-- careers (owner's call): 8 young stars (row 1), 12 rising (row 2) and 12 newcomers (row 3). Three
		-- Hindi faces (Noor, Zoya, Rutvi) look alike, so they're given different careers.
		-- Hindi film
		{ "Noor Grewal", "punjabi", 22, 1, "mumbai", 87, 1400 },
		{ "Kavya Thakkar", "gujarati", 21, 3, "mumbai", 60, 90 },
		{ "Rimjhim Sen", "bengali", 20, 2, "mumbai", 74, 450 },
		{ "Zoya Razdan", "kashmiri", 23, 2, "mumbai", 76, 500 },
		{ "Saee Kulkarni", "marathi", 21, 3, "mumbai", 58, 70 },
		{ "Anvi Jha", "bihari", 21, 3, "mumbai", 56, 60 },
		{ "Dilnaz Batliwala", "parsi", 23, 1, "mumbai", 85, 1200 },
		{ "Rutvi Rathore", "marwari", 22, 2, "mumbai", 72, 400 },
		-- South Indian and other Indian film
		{ "Yazhini Murugan", "tamil", 22, 1, "bengaluru", 86, 1100 },
		{ "Vennela Gaddam", "telugu", 22, 2, "bengaluru", 75, 450 },
		{ "Nila Kurian", "malayali", 20, 3, "bengaluru", 57, 60 },
		{ "Bhoomika Hegde", "kannada", 23, 2, "bengaluru", 73, 400 },
		{ "Ritushree Bora", "northeast", 22, 3, "mumbai", 55, 50 },
		{ "Thoibi Ningthoujam", "northeast", 21, 3, "mumbai", 54, 50 },
		{ "Liane Dsouza", "goan", 23, 2, "mumbai", 72, 380 },
		{ "Aafreen Quadri", "indian", 22, 1, "bengaluru", 84, 1000 },
		-- America and Britain
		{ "Hadley Brooks", "white", 21, 2, "losangeles", 76, 600 },
		{ "Imani Clarke", "black", 21, 1, "newyork", 87, 1500 },
		{ "Paloma Reyes", "latina", 20, 3, "losangeles", 60, 120 },
		{ "Vivian Lau", "chinese", 23, 2, "sanfrancisco", 74, 500 },
		{ "Poppy Hartwell", "english", 21, 1, "london", 86, 1300 },
		{ "Temi Okafor", "black_uk", 20, 3, "london", 57, 90 },
		{ "Aoife Brennan", "irish", 21, 3, "london", 59, 100 },
		{ "Hira Malik", "british_pakistani", 23, 2, "london", 73, 400 },
		-- the rest of the world
		{ "Capucine Laurent", "french", 22, 3, "london", 61, 130 },
		{ "Bianca Ferraro", "italian", 24, 1, "london", 85, 1200 },
		{ "Han Yu-jin", "korean", 20, 2, "losangeles", 77, 600 },
		{ "Mio Takeda", "japanese", 22, 3, "losangeles", 58, 100 },
		{ "Bruna Teixeira", "latina", 23, 2, "newyork", 75, 500 },
		{ "Ela Yildiz", "expat", 24, 3, "london", 56, 80 },
		{ "Andrea Villanueva", "filipina", 21, 1, "losangeles", 84, 1000 },
		{ "Lucia Navarro", "expat", 23, 2, "london", 72, 380 },
	},
	actors = {
		-- Indian film
		{ "Vikramaditya Sood", "punjabi", 62, 1, "mumbai", 95, 9000 },
		{ "Faraz Durrani", "kashmiri", 58, 1, "mumbai", 92, 8000 },
		{ "Arivazhagan Raj", "tamil", 55, 1, "bengaluru", 94, 8500 },
		{ "Rudra Kothapalli", "telugu", 45, 1, "bengaluru", 93, 7500 },
		{ "Angad Grewal", "punjabi", 38, 2, "mumbai", 84, 3000 },
		{ "Aditya Nallamothu", "telugu", 40, 2, "bengaluru", 82, 2500 },
		{ "Jithin Kurian", "malayali", 37, 2, "bengaluru", 80, 1500 },
		-- America
		{ "Grant Calloway", "white", 50, 1, "losangeles", 90, 4500 },
		{ "Desmond Hargrove", "black", 55, 1, "newyork", 89, 4000 },
		{ "Rafael Ortiz", "puertorican", 45, 1, "losangeles", 86, 3000 },
		{ "Dominic Ferraro", "italian", 38, 1, "newyork", 87, 3200 },
		{ "Tyler Beckett", "white", 30, 2, "losangeles", 80, 1200 },
		{ "Eli Rosen", "jewish", 32, 2, "newyork", 76, 900 },
		{ "Marcus Ellery", "mixed", 33, 2, "losangeles", 78, 1000 },
		{ "Rohan Iyer", "indian_am", 32, 2, "losangeles", 77, 900 },
		-- Britain, Europe and the world
		{ "Edmund Ashcroft", "english", 47, 1, "london", 88, 3500 },
		{ "Declan Moran", "irish", 52, 1, "london", 85, 2800 },
		{ "Laurent Delacroix", "french", 45, 1, "london", 84, 2500 },
		{ "Jang Tae-sung", "korean", 48, 1, "losangeles", 89, 3000 },
		{ "Callum Strachan", "scottish", 33, 2, "london", 79, 1100 },
		{ "Mateo Iturbe", "latina", 33, 2, "london", 77, 900 },
		{ "Lachlan Reid", "anglo", 34, 2, "melbourne", 80, 1200 },
	},
}
