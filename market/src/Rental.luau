-- The kiosk rentals' book-keeping. Plain Luau: every function takes the book and returns the new one, so the same code
-- runs inside DataStore UpdateAsync and in the tests.
-- A kiosk has a draft only its owner sees, and what everyone sees. Edits go to the draft; going live copies it over.
-- book = { [userId as text] = { name, till, live, items = { assetId }, hue, draft = { items, hue }, at, receipts } }
local Rental = {}

Rental.PRODUCT = 3750099721 -- the developer product a week costs; 0 = kiosks can only be set up, not opened
Rental.PRICE = 250 -- Robux, shown until the live price is read
Rental.DAYS = 7
Rental.KIOSKS = 8
Rental.ITEMS = 3
Rental.TURN = 600 -- seconds a set of kiosks stays up when more are rented than fit
Rental.HUES = { "FF78BE", "9676FF", "7AFACD", "FFB04A", "5AA2FF", "FF6B5E" }
local KEEP_RECEIPTS = 30
local DAY = 86400

local function row(book: any, user: number, now: number): any
	local key = tostring(user)
	local r = book[key]
	if type(r) ~= "table" then
		r = { name = "", till = 0, live = false, items = {}, hue = 1, at = now, receipts = {} }
		book[key] = r
	end
	return r
end

-- a paid receipt. Adds DAYS to what's left; the same receipt twice only counts once
function Rental.pay(book: any, user: number, name: string, receipt: string, now: number): (any, boolean)
	local r = row(book, user, now)
	r.receipts = r.receipts or {}
	if table.find(r.receipts, receipt) then
		return book, false
	end
	table.insert(r.receipts, receipt)
	while #r.receipts > KEEP_RECEIPTS do
		table.remove(r.receipts, 1)
	end
	r.name, r.at = name, now
	r.till = math.max(r.till or 0, now) + Rental.DAYS * DAY
	if r.opening then -- they paid from "Open to everyone"
		r.opening = nil
		Rental.show(book, user, true, now)
	end
	return book, true
end

-- save the draft: free, and only its owner sees it
function Rental.stock(book: any, user: number, name: string, items: { number }, hue: number, now: number): any
	local r = row(book, user, now)
	r.name, r.at = name, now
	r.draft = { items = table.move(items, 1, math.min(#items, Rental.ITEMS), 1, {}), hue = if Rental.HUES[hue] then hue else 1 }
	return book
end

-- on: the draft becomes what everyone sees, if there's paid time (else it opens once the week is paid for).
-- off: back to only its owner; the paid time keeps running
function Rental.show(book: any, user: number, on: boolean, now: number): any
	local r = row(book, user, now)
	if not on then
		r.live, r.opening = false, nil
	elseif (r.till or 0) > now and r.draft and #r.draft.items > 0 then
		r.live, r.items, r.hue, r.opening = true, table.clone(r.draft.items), r.draft.hue, nil
	else
		r.opening = true
	end
	return book
end

-- forget drafts nobody paid for after 60 days, and ended ones after 60 days (their receipts guard against a late repeat)
function Rental.prune(book: any, now: number): any
	for key, r in table.clone(book) do
		local ended = (r.till or 0) + 60 * DAY < now
		if (#(r.receipts or {}) == 0 and (r.at or 0) + 60 * DAY < now) or (#(r.receipts or {}) > 0 and ended) then
			book[key] = nil
		end
	end
	return book
end

-- the rented kiosks with something on them, in an order every server agrees on
function Rental.open(book: any, now: number): { any }
	local out = {}
	for key, r in book do
		if type(r) == "table" and r.live == true and (r.till or 0) > now and #(r.items or {}) > 0 then
			table.insert(out, { user = tonumber(key), name = r.name, items = r.items, hue = r.hue or 1, till = r.till })
		end
	end
	table.sort(out, function(a, b)
		return a.user < b.user
	end)
	return out
end

-- which of them are up now: all of them when they fit, else everyone gets the same share of the time
function Rental.upNow(open: { any }, now: number): { any }
	local n = #open
	if n <= Rental.KIOSKS then
		return open
	end
	local first = math.floor(now / Rental.TURN) * Rental.KIOSKS
	local out = {}
	for i = 0, Rental.KIOSKS - 1 do
		table.insert(out, open[(first + i) % n + 1])
	end
	return out
end

return Rental
