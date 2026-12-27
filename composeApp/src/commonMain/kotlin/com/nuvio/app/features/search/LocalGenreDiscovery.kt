package com.nuvio.app.features.search

import com.nuvio.app.features.home.MetaPreview

internal data class LocalGenreTile(val name: String, val artwork: String)

private fun genreKey(value: String): String = when (val key = value.trim().lowercase()) {
    "sci-fi", "sci fi", "science-fiction" -> "science fiction"
    else -> key
}

internal fun sameDiscoveryGenre(first: String, second: String): Boolean = genreKey(first) == genreKey(second)

/** Uses only already loaded metadata; never fabricates a genre or source. */
internal fun localGenreTiles(items: List<MetaPreview>): List<LocalGenreTile> {
    val genres = linkedMapOf<String, LocalGenreTile>()
    items.forEach { item ->
        val artwork = sequenceOf(item.banner, item.landscapePoster, item.poster)
            .firstOrNull { !it.isNullOrBlank() } ?: return@forEach
        item.genres.forEach { raw ->
            val name = raw.trim()
            val key = genreKey(name)
            if (name.isNotEmpty() && !genres.containsKey(key)) {
                genres[key] = LocalGenreTile(name, artwork)
            }
        }
    }
    return genres.values.sortedBy { it.name.lowercase() }
}

internal fun localGenreItems(items: List<MetaPreview>, genre: String): List<MetaPreview> =
    items.asSequence()
        .filter { item -> item.genres.any { genreKey(it) == genreKey(genre) } }
        .distinctBy { item -> item.type.lowercase() to item.id }
        .toList()
