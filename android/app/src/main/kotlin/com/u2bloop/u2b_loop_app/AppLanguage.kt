package com.u2bloop.u2b_loop_app

import java.util.Locale

/// 通知・PiP のボタン・書き出しのエラー文の言葉。アプリの中の言語の設定に合わせるので
/// strings.xml（端末の言語で決まる）ではなくここで選ぶ。Flutter から setLanguage が届くまでは端末の言語
object AppLanguage {
    @Volatile
    var japanese = Locale.getDefault().language == "ja"

    fun tr(ja: String, en: String) = if (japanese) ja else en
}
