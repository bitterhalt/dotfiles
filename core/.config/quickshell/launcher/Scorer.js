.pragma library

function tokenize(text) {
    return String(text || "")
        .toLowerCase()
        .trim()
        .split(/[\s\-_]+/)
        .filter(word => word.length > 0)
}

function wordBoundaryMatchTokens(words, queryWords) {
    if (queryWords.length === 0 || queryWords.length > words.length)
        return false

    for (let i = 0; i <= words.length - queryWords.length; ++i) {
        let matches = true

        for (let j = 0; j < queryWords.length; ++j) {
            if (!words[i + j].startsWith(queryWords[j])) {
                matches = false
                break
            }
        }

        if (matches)
            return true
    }

    return false
}

function wordBoundaryMatch(text, query) {
    return wordBoundaryMatchTokens(tokenize(text), tokenize(query))
}

function levenshteinDistance(left, right) {
    const previous = new Array(right.length + 1)
    const current = new Array(right.length + 1)

    for (let j = 0; j <= right.length; ++j)
        previous[j] = j

    for (let i = 1; i <= left.length; ++i) {
        current[0] = i

        for (let j = 1; j <= right.length; ++j) {
            const cost = left[i - 1] === right[j - 1] ? 0 : 1
            current[j] = Math.min(
                previous[j] + 1,
                current[j - 1] + 1,
                previous[j - 1] + cost
            )
        }

        for (let j = 0; j <= right.length; ++j)
            previous[j] = current[j]
    }

    return previous[right.length]
}

function fuzzyScoreCandidates(candidates, query) {
    if (query.length < 3)
        return 0

    const maxDistance = query.length === 3
        ? 1
        : query.length <= 6 ? 2 : 3
    let best = 0

    for (const candidate of candidates) {
        if (Math.abs(candidate.length - query.length) > maxDistance)
            continue

        const distance = levenshteinDistance(candidate, query)
        if (distance <= maxDistance) {
            best = Math.max(
                best,
                1 - distance / Math.max(candidate.length, query.length)
            )
        }
    }

    return best
}

function fuzzyScore(text, query) {
    return fuzzyScoreCandidates([text].concat(tokenize(text)), query)
}

// Desktop entries are static, while launcher scoring runs once per keystroke
// for every entry. Cache the normalized fields and name tokens per entry so a
// typed query only pays for its own tokenization.
function buildApplicationIndex(entry) {
    const name = String(entry.name || "")

    return {
        entry: entry,
        text: entry.name || entry.id || "",
        subtitle: entry.genericName || entry.comment || "",
        icon: entry.icon || "",
        loweredName: name.toLowerCase(),
        loweredGeneric: String(entry.genericName || "").toLowerCase(),
        loweredComment: String(entry.comment || "").toLowerCase(),
        loweredId: String(entry.id || "").toLowerCase(),
        loweredKeywords: [...(entry.keywords || [])].join(" ").toLowerCase(),
        tokens: tokenize(name)
    }
}

function scoreApplicationIndexed(record, query, queryTokens) {
    if (record.loweredName === query)
        return 10000
    if (record.loweredName.startsWith(query))
        return 5000
    if (wordBoundaryMatchTokens(record.tokens, queryTokens))
        return 3000
    if (record.loweredGeneric.startsWith(query))
        return 800
    if (record.loweredName.includes(query))
        return 500
    if (record.loweredGeneric.includes(query))
        return 400
    if (record.loweredId.includes(query))
        return 350
    if (record.loweredKeywords.includes(query))
        return 300
    if (record.loweredComment.includes(query))
        return 50

    return fuzzyScoreCandidates([record.loweredName].concat(record.tokens), query) * 100
}

function scoreApplication(entry, query) {
    return scoreApplicationIndexed(buildApplicationIndex(entry), query, tokenize(query))
}

// Emoji names are short and numerous; fuzzy matching creates unrelated hits.
function scoreEmoji(name, query) {
    const value = String(name || "").toLowerCase()
    query = String(query || "").trim().toLowerCase()

    if (query === "")
        return 0

    if (value === query)
        return 10000
    if (value.startsWith(query))
        return 5000
    if (wordBoundaryMatch(value, query))
        return 3000
    if (value.includes(query))
        return 500

    const tokens = tokenize(query)
    const words = tokenize(value)
    if (tokens.length > 1
            && tokens.every(token => words.some(word => word.startsWith(token))))
        return 1000

    return 0
}

// dmenu lines can be anything (paths, commands, sentences): no fuzzy matching,
// but multi-word queries match when every word appears somewhere in the line.
function scoreLine(text, query) {
    const value = String(text || "").toLowerCase()

    if (value === query)
        return 10000
    if (value.startsWith(query))
        return 5000
    if (wordBoundaryMatch(value, query))
        return 3000
    if (value.includes(query))
        return 500

    const tokens = query.split(/\s+/).filter(token => token.length > 0)
    if (tokens.length > 1 && tokens.every(token => value.includes(token)))
        return 300

    return 0
}
