package com.th3enforcer.app

data class ArgSpec(
    val key: String,
    val label: String,
    val type: String,
    val flag: String = "",
    val placeholder: String = "",
    val required: Boolean = false,
    val options: List<String> = emptyList(),
    val default: String = ""
)

data class ModuleDef(
    val id: String,
    val name: String,
    val category: String,
    val description: String,
    val exec: String,
    val args: List<ArgSpec> = emptyList()
)
