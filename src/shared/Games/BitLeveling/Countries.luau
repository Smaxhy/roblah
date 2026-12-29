--[[
	THE COUNTRIES (BitLeveling): where a life can be born, and the names people have there.

	The life creator's WHERE step picks a country here first, then one of its cities (the cities
	are Spec.world.districts: each has `country` = one of these ids). The FAMILY step spins a
	family name from that country's list (Houses.luau tags every name with its countries), and
	everyone a life is born among, and the people it meets where it lives, get first names and
	family names from this list (Sim:randomName, Variety's people). Foreign Hunters and the
	roster's people keep their own names.

	Solo Leveling's world has Hunters in every one of these countries. Its Associations, guilds
	and Gates are canon's kind of thing; every name below is an ordinary name of the country, and
	none is a canon person's (no Jinwoo, Haein, Thomas, Christopher, Siddharth, Zhigang, Yuri...).

	A country: { id, name, short, adj, flag = { {r,g,b} x3 }, flagDir = "h" | "v", dot?, line,
	  first = { m = { ... }, f = { ... } }, last = { ... } }
	  flag      three stripes in the country's colours (the WHERE cards draw them)
	  dot       a disc over them: { colors = { {r,g,b}, ... } (two: top and bottom halves), x, y,
	            size } (x, y: its centre, 0..1; size: a share of the flag's height)
	  line      a short line for the WHERE card (simple words: young players read it)
	  first     first names (m and f: a mother and a father are named from their own list)
	  last      family names of the people around you (your own family's comes from the spin)
]]

local Countries = {}

Countries.order = { "korea", "japan", "china", "usa", "india", "uk", "france", "germany", "russia", "brazil", "canada" }

local W, R, B = { 245, 245, 245 }, { 205, 46, 58 }, { 0, 71, 160 }

Countries.byId = {
	korea = {
		name = "South Korea", short = "Korea", adj = "Korean",
		flag = { W, W, W }, flagDir = "h", dot = { colors = { R, B }, x = 0.5, y = 0.5, size = 0.6 },
		line = "Where the story happens. Lots of Gates and famous guilds.",
		first = {
			m = { "Minjun", "Seojun", "Doyun", "Jiho", "Hajun", "Eunwoo", "Siwoo", "Junseo", "Taeyang", "Hyunwoo", "Dongha", "Jaewon", "Sungmin", "Kyungho", "Yejun", "Geonwoo" },
			f = { "Seoyeon", "Jiwoo", "Haeun", "Sua", "Yuna", "Chaewon", "Jiyoon", "Minseo", "Dahyun", "Soyeon", "Hayoung", "Eunji", "Yerin", "Nari", "Seo-yun", "Gaeun" },
		},
		last = { "Kim", "Lee", "Park", "Choi", "Jung", "Kang", "Cho", "Yoon", "Jang", "Lim", "Han", "Oh", "Seo", "Shin", "Kwon", "Hwang", "Ahn", "Song", "Jeon", "Hong", "Moon", "Yang", "Bae", "Nam" },
	},
	japan = {
		name = "Japan", short = "Japan", adj = "Japanese",
		flag = { W, W, W }, flagDir = "h", dot = { colors = { { 188, 0, 45 } }, x = 0.5, y = 0.5, size = 0.6 },
		line = "Huge cities, old temples, and proud guilds.",
		first = {
			m = { "Haruto", "Ren", "Sota", "Kaito", "Yuto", "Daisuke", "Kenta", "Shun", "Takumi", "Riku", "Hayato", "Kosuke", "Yuma", "Itsuki" },
			f = { "Yui", "Aoi", "Mei", "Hina", "Rin", "Saki", "Emi", "Nanami", "Ayaka", "Mio", "Kazuha", "Sakura", "Akari", "Honoka" },
		},
		last = { "Sato", "Suzuki", "Takahashi", "Tanaka", "Watanabe", "Ito", "Yamamoto", "Nakamura", "Kobayashi", "Yoshida", "Yamada", "Sasaki", "Inoue", "Kimura", "Hayashi", "Mori", "Ishikawa", "Ogawa", "Fujita", "Okada" },
	},
	china = {
		name = "China", short = "China", adj = "Chinese",
		flag = { { 222, 41, 16 }, { 222, 41, 16 }, { 222, 41, 16 } }, flagDir = "h", dot = { colors = { { 255, 222, 0 } }, x = 0.24, y = 0.32, size = 0.38 },
		line = "Giant cities. Hunters there work for the state.",
		first = {
			m = { "Hao", "Jun", "Yifan", "Rui", "Bo", "Tao", "Kai", "Peng", "Lei", "Zhen", "Wei", "Haoran", "Zihan", "Jie" },
			f = { "Mei", "Xiaoyu", "Lan", "Ning", "Qing", "Shu", "Ying", "Xin", "Yue", "Fang", "Jing", "Yuxi", "Ruoxi", "Lili" },
		},
		last = { "Wang", "Li", "Zhang", "Chen", "Huang", "Zhao", "Wu", "Zhou", "Xu", "Sun", "Zhu", "Guo", "Lin", "Gao", "Luo", "Tang", "He", "Deng" },
	},
	usa = {
		name = "the United States", short = "USA", adj = "American",
		flag = { { 60, 59, 110 }, W, { 178, 34, 52 } }, flagDir = "h",
		line = "Rich guilds, and more Hunters than anywhere.",
		first = {
			m = { "Marcus", "Theo", "Calvin", "Owen", "Felix", "Desmond", "Wesley", "Hugo", "Jasper", "Malik", "Simon", "Daniel", "Eli", "Mateo" },
			f = { "Dana", "Elena", "Rosa", "Nadia", "Lena", "June", "Iris", "Carmen", "Tess", "Maya", "Nora", "Paige", "Grace", "Sofia" },
		},
		last = { "Smith", "Johnson", "Garcia", "Williams", "Brown", "Jones", "Miller", "Davis", "Rodriguez", "Martinez", "Wilson", "Anderson", "Moore", "Jackson", "Harris", "Clark", "Lewis", "Robinson", "Nguyen", "Thompson" },
	},
	india = {
		name = "India", short = "India", adj = "Indian",
		flag = { { 255, 153, 51 }, W, { 19, 136, 8 } }, flagDir = "h", dot = { colors = { { 0, 0, 128 } }, x = 0.5, y = 0.5, size = 0.26 },
		line = "Busy, crowded cities. A Gate is never far from people.",
		first = {
			m = { "Arjun", "Rohan", "Vikram", "Kabir", "Nikhil", "Dev", "Aditya", "Ravi", "Sameer", "Anil", "Vivek", "Rahul", "Imran", "Kiran" },
			f = { "Priya", "Meera", "Ananya", "Isha", "Tara", "Sana", "Lakshmi", "Neha", "Pooja", "Divya", "Kavya", "Asha", "Riya", "Zoya" },
		},
		last = { "Sharma", "Patel", "Singh", "Kumar", "Gupta", "Khan", "Das", "Mehta", "Verma", "Joshi", "Rao", "Iyer", "Nair", "Reddy", "Desai", "Menon", "Kapoor", "Bose" },
	},
	uk = {
		name = "the United Kingdom", short = "UK", adj = "British",
		flag = { { 1, 33, 105 }, W, { 200, 16, 46 } }, flagDir = "h",
		line = "Rain, old towns, and careful Hunters.",
		first = {
			m = { "Oliver", "Harry", "George", "Alfie", "Jack", "Callum", "Rory", "Finlay", "Ewan", "Toby", "Arthur", "Rhys", "Freddie", "Archie" },
			f = { "Amelia", "Isla", "Ava", "Freya", "Poppy", "Imogen", "Esme", "Niamh", "Eilidh", "Harriet", "Ruby", "Florence", "Matilda", "Cerys" },
		},
		last = { "Smith", "Jones", "Taylor", "Brown", "Williams", "Wilson", "Evans", "Davies", "Roberts", "Walker", "Wright", "Hughes", "Edwards", "Green", "Hall", "Wood", "Campbell", "Stewart", "Murphy", "Kelly" },
	},
	france = {
		name = "France", short = "France", adj = "French",
		flag = { { 0, 85, 164 }, W, { 239, 65, 53 } }, flagDir = "v",
		line = "Old streets, good bread, and proud guilds.",
		first = {
			m = { "Louis", "Gabriel", "Jules", "Arthur", "Leo", "Mathis", "Raphael", "Antoine", "Etienne", "Baptiste", "Lucas", "Nathan", "Maxime", "Remi" },
			f = { "Louise", "Jade", "Chloe", "Manon", "Camille", "Lea", "Juliette", "Margot", "Ines", "Clemence", "Elise", "Anais", "Romane", "Celine" },
		},
		last = { "Martin", "Bernard", "Dubois", "Robert", "Richard", "Petit", "Durand", "Leroy", "Lambert", "Simon", "Laurent", "Lefebvre", "Michel", "Fournier", "Girard", "Bonnet", "Mercier", "Rousseau" },
	},
	germany = {
		name = "Germany", short = "Germany", adj = "German",
		flag = { { 30, 30, 30 }, { 221, 0, 0 }, { 255, 206, 0 } }, flagDir = "h",
		line = "Neat cities and very well-trained Hunters.",
		first = {
			m = { "Lukas", "Felix", "Jonas", "Leon", "Maximilian", "Paul", "Elias", "Finn", "Niklas", "Tobias", "Jannik", "Moritz", "Henrik", "Florian" },
			f = { "Mia", "Emma", "Hannah", "Lena", "Sophie", "Marie", "Clara", "Johanna", "Greta", "Frieda", "Katharina", "Annika", "Leonie", "Ida" },
		},
		last = { "Muller", "Schmidt", "Schneider", "Fischer", "Weber", "Meyer", "Wagner", "Becker", "Schulz", "Hoffmann", "Koch", "Richter", "Klein", "Wolf", "Neumann", "Braun", "Zimmermann", "Hartmann" },
	},
	russia = {
		name = "Russia", short = "Russia", adj = "Russian",
		flag = { W, { 0, 57, 166 }, { 213, 43, 30 } }, flagDir = "h",
		line = "Huge and cold. Gates open in the snow.",
		first = {
			m = { "Ivan", "Dmitri", "Alexei", "Mikhail", "Sergei", "Nikolai", "Pavel", "Andrei", "Kirill", "Artyom", "Maxim", "Roman", "Timur", "Gleb" },
			f = { "Anastasia", "Daria", "Polina", "Sofia", "Ekaterina", "Yelena", "Olga", "Irina", "Svetlana", "Vera", "Ksenia", "Alina", "Natalia", "Masha" },
		},
		last = { "Ivanov", "Smirnov", "Kuznetsov", "Popov", "Vasiliev", "Petrov", "Sokolov", "Mikhailov", "Novikov", "Fedorov", "Morozov", "Volkov", "Alekseev", "Lebedev", "Semenov", "Egorov", "Pavlov", "Kozlov" },
	},
	brazil = {
		name = "Brazil", short = "Brazil", adj = "Brazilian",
		flag = { { 0, 156, 59 }, { 0, 156, 59 }, { 0, 156, 59 } }, flagDir = "h", dot = { colors = { { 255, 223, 0 }, { 0, 39, 118 } }, x = 0.5, y = 0.5, size = 0.62 },
		line = "Big cities, beaches, and loud, happy guilds.",
		first = {
			m = { "Joao", "Pedro", "Lucas", "Gabriel", "Mateus", "Rafael", "Thiago", "Bruno", "Caio", "Davi", "Enzo", "Gustavo", "Vinicius", "Felipe" },
			f = { "Ana", "Beatriz", "Larissa", "Camila", "Fernanda", "Juliana", "Leticia", "Mariana", "Isabela", "Gabriela", "Luana", "Bianca", "Renata", "Yasmin" },
		},
		last = { "Silva", "Santos", "Oliveira", "Souza", "Rodrigues", "Ferreira", "Alves", "Pereira", "Lima", "Gomes", "Costa", "Ribeiro", "Martins", "Carvalho", "Almeida", "Lopes", "Barbosa", "Rocha" },
	},
	canada = {
		name = "Canada", short = "Canada", adj = "Canadian",
		flag = { { 216, 6, 33 }, W, { 216, 6, 33 } }, flagDir = "v", dot = { colors = { { 216, 6, 33 } }, x = 0.5, y = 0.5, size = 0.4 },
		line = "Big forests, long winters, and friendly guilds.",
		first = {
			m = { "Liam", "Noah", "Ethan", "Logan", "Owen", "Nathan", "Mathieu", "Olivier", "Tyler", "Jacob", "Benjamin", "Samuel", "Xavier", "Felix" },
			f = { "Charlotte", "Olivia", "Emma", "Chloe", "Madison", "Avery", "Sophie", "Gabrielle", "Rosalie", "Megan", "Brooke", "Claire", "Leah", "Ella" },
		},
		last = { "Smith", "Brown", "Tremblay", "Martin", "Roy", "Wilson", "Gagnon", "Johnson", "MacDonald", "Taylor", "Cote", "Campbell", "Anderson", "Bouchard", "Gauthier", "Morin", "Lavoie", "Fortin" },
	},
}

-- the news's own voice in each city (a district's `newsTone`): the WHERE card says it in a
-- word, and the news's blurbs (NewsLines.luau, `t = tone`) sound like it
Countries.tones = {
	calm = "Calm",
	loud = "Loud",
	official = "Official",
	proud = "Proud",
	worried = "Worried",
}

-- how often Gates open in a city, in a word (a district's `gates` x `danger`)
function Countries.gateWord(d: any): string
	local g = (tonumber(d and d.gates) or 1) * (tonumber(d and d.danger) or 1)
	if g >= 1.12 then
		return "Lots of Gates"
	elseif g >= 0.97 then
		return "Some Gates"
	end
	return "Few Gates"
end

-- every first name of a country (both lists), for the player's own and for anyone
local function allFirst(c: any): { string }
	local out = {}
	for _, n in c.first.m do
		table.insert(out, n)
	end
	for _, n in c.first.f do
		table.insert(out, n)
	end
	return out
end

-- pack.names.byCountry: { [id] = { first, m, f, last } } (Sim:randomName and Variety read it)
function Countries.names(): { [string]: any }
	local out = {}
	for _, id in Countries.order do
		local c = Countries.byId[id]
		out[id] = { first = allFirst(c), m = c.first.m, f = c.first.f, last = c.last }
	end
	return out
end

-- what the creator's WHERE step shows of each country
function Countries.view(): { any }
	local out = {}
	for _, id in Countries.order do
		local c = Countries.byId[id]
		-- (first: the creator's random-name button; last: the names it flickers through before
		-- the family spin lands)
		table.insert(out, { id = id, name = c.name, short = c.short, adj = c.adj, flag = c.flag, flagDir = c.flagDir, dot = c.dot, line = c.line, first = c.first, last = c.last })
	end
	return out
end

for _, id in Countries.order do
	Countries.byId[id].id = id
end

return Countries
