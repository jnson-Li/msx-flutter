package com.app.cv.util

import kotlin.properties.ReadWriteProperty
import kotlin.reflect.KProperty

class Preference<T>(val name: String, val default: T) : ReadWriteProperty<Any?, T> {

    override fun getValue(thisRef: Any?, property: KProperty<*>): T {
        return findPreference(name)
    }

    override fun setValue(thisRef: Any?, property: KProperty<*>, value: T) {
        putPreference(name, value)
    }

    private fun findPreference(key: String): T {

        return when (default) {
                is String -> SPUtils.getInstance().getString(key,default)
                is Int -> SPUtils.getInstance().getInt(key,default)
                is Boolean ->SPUtils.getInstance().getBoolean(key,default)
                is Long ->SPUtils.getInstance().getLong(key,default)
                is Float -> SPUtils.getInstance().getFloat(key,default)
                else -> throw IllegalArgumentException("Unsupported type.")
            }
         as T
    }

    private fun putPreference(key: String, value: T) {
        when (value) {
                is String ->SPUtils.getInstance().put(key,value)
                is Int -> SPUtils.getInstance().put(key,value)
                is Boolean -> SPUtils.getInstance().put(key,value)
                is Long -> SPUtils.getInstance().put(key,value)
                is Float ->SPUtils.getInstance().put(key,value)
                else -> throw IllegalArgumentException("Unsupported type.")
            }
    }



}