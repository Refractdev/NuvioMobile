package com.nuvio.app.features.details

import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class MetaSectionOrderTest {
    private fun item(key: MetaScreenSectionKey, order: Int) = MetaScreenSectionItem(
        key = key, title = "", description = "", enabled = true, order = order,
    )

    @Test
    fun defaultCanUseEditorialOrderButCustomOrderIsPreserved() {
        val defaults = MetaScreenSectionKey.entries.mapIndexed { index, key -> item(key, index) }
        assertTrue(isDefaultMetaSectionOrder(defaults))
        val custom = defaults.toMutableList().apply { add(2, removeAt(6)) }
        assertFalse(isDefaultMetaSectionOrder(custom))
        assertFalse(isDefaultMetaSectionOrder(emptyList()))
    }
}
