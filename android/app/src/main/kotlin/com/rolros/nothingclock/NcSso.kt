package com.rolros.nothingclock

import android.accounts.Account
import android.accounts.AccountManager
import android.content.Context

object NcSso {
    fun getAccounts(context: Context): List<String> {
        val am = AccountManager.get(context)
        val accounts = am.getAccountsByType("org.owncloud")
        return accounts.map { it.name }
    }
}
