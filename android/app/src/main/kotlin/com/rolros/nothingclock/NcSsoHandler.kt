package com.rolros.nothingclock

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.google.gson.Gson
import com.nextcloud.android.sso.api.NextcloudAPI
import com.nextcloud.android.sso.aidl.NextcloudRequest
import com.nextcloud.android.sso.exceptions.NextcloudHttpRequestFailedException
import com.nextcloud.android.sso.model.SingleSignOnAccount
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.InputStreamReader
import java.util.concurrent.Executors

class NcSsoHandler(private val context: Context) : MethodChannel.MethodCallHandler {
    private val executor = Executors.newCachedThreadPool()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "request") {
            executor.execute {
                try {
                    val method = call.argument<String>("method") ?: "GET"
                    val fullUrl = call.argument<String>("url") ?: ""
                    val body = call.argument<String>("body")
                    val headers = call.argument<Map<String, String>>("headers") ?: emptyMap()

                    val accountMap = call.argument<Map<String, String>>("account")!!
                    val loginName = accountMap["loginName"] ?: ""
                    val userId = accountMap["userId"] ?: ""
                    val token = accountMap["appPassword"] ?: ""
                    val server = accountMap["server"] ?: ""
                    val type = accountMap["type"] ?: "org.owncloud"

                    val ssoAccount = SingleSignOnAccount(loginName, userId, token, server, type)
                    val ncApi = NextcloudAPI(context, ssoAccount, Gson())

                    var relativeUrl = fullUrl
                    if (server.isNotEmpty() && relativeUrl.startsWith(server)) {
                        relativeUrl = relativeUrl.substring(server.length)
                    }
                    if (!relativeUrl.startsWith("/")) {
                        relativeUrl = "/$relativeUrl"
                    }

                    val reqBuilder = NextcloudRequest.Builder()
                        .setMethod(method)
                        .setUrl(relativeUrl)

                    if (headers.isNotEmpty()) {
                        val multiHeaders = headers.mapValues { listOf(it.value) }
                        reqBuilder.setHeader(multiHeaders)
                    }

                    // Only set request body for PUT / POST when body is non-empty
                    if (!body.isNullOrEmpty() && (method.equals("PUT", ignoreCase = true) || method.equals("POST", ignoreCase = true))) {
                        reqBuilder.setRequestBody(body)
                    }

                    val response = ncApi.performNetworkRequestV2(reqBuilder.build())
                    val responseStr = if (response?.body != null) {
                        try {
                            InputStreamReader(response.body).use { it.readText() }
                        } catch (e: Exception) {
                            ""
                        }
                    } else {
                        ""
                    }

                    mainHandler.post {
                        result.success(mapOf(
                            "statusCode" to 200,
                            "body" to responseStr
                        ))
                    }
                } catch (e: NextcloudHttpRequestFailedException) {
                    mainHandler.post {
                        result.success(mapOf(
                            "statusCode" to e.statusCode,
                            "error" to e.message
                        ))
                    }
                } catch (e: Exception) {
                    mainHandler.post {
                        result.error("ERROR", e.message ?: "Unknown error", null)
                    }
                }
            }
        } else {
            result.notImplemented()
        }
    }
}
