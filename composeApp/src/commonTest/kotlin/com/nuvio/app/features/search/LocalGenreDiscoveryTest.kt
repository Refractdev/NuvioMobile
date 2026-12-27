package com.nuvio.app.features.search

import com.nuvio.app.features.home.MetaPreview
import kotlin.test.Test
import kotlin.test.assertEquals

class LocalGenreDiscoveryTest {
    @Test
    fun genreTilesRequireArtworkAndPreserveOriginalNames() {
        val items = listOf(
            MetaPreview(id = "1", type = "movie", name = "First", banner = "image-1", genres = listOf(" Action ", "Drama")),
            MetaPreview(id = "2", type = "series", name = "Second", poster = "image-2", genres = listOf("action", "Crime")),
            MetaPreview(id = "3", type = "movie", name = "No artwork", genres = listOf("Mystery")),
        )
        val tiles = localGenreTiles(items)
        assertEquals(listOf("Action", "Crime", "Drama"), tiles.map { it.name })
        assertEquals("image-1", tiles.first().artwork)
    }

    @Test
    fun localResultsMatchWithoutCaseAndDeduplicateByTypeAndId() {
        val items = listOf(
            MetaPreview(id = "1", type = "movie", name = "First", genres = listOf("Action")),
            MetaPreview(id = "1", type = "movie", name = "Duplicate", genres = listOf(" action ")),
            MetaPreview(id = "1", type = "series", name = "Same id, another type", genres = listOf("ACTION")),
            MetaPreview(id = "2", type = "movie", name = "Other", genres = listOf("Drama")),
        )
        assertEquals(listOf("First", "Same id, another type"), localGenreItems(items, " action ").map { it.name })
    }

    @Test
    fun scienceFictionAliasesShareOneTileAndFindAllMatchingTitles() {
        val items = listOf(
            MetaPreview(id = "1", type = "movie", name = "First", poster = "image-1", genres = listOf("Sci-Fi")),
            MetaPreview(id = "2", type = "movie", name = "Second", poster = "image-2", genres = listOf("Science Fiction")),
        )
        assertEquals(1, localGenreTiles(items).size)
        assertEquals(listOf("First", "Second"), localGenreItems(items, "Sci-Fi").map { it.name })
    }
}
