// 画面ロード時のイベント処理
window.addEventListener("load", function() {

	// -------------------------------------------------
	// 関数
	// -------------------------------------------------
	console.log("▼関数");
	// /コード２
	var count = 0;
	var counter;

	// 普通の書き方
	function plus2() {
		return count++;
	}
	console.log(plus2());
	console.log(plus2());

	// クロージャを使用しない
	counter = function plus1() {
		return count++;
	}
	console.log(counter());
	console.log(counter());

	// クロージャを使用
	// 　関数オブジェクトをリターンする関数
	function createCounter() {
		var n = 0;
		// クロージャを作成して返す
		return function() {
			return n++;
		};
	}
	// createCounter()を呼び出し、
	// 戻り値 (関数オブジェクト) を変数に格納しておく
	counter = createCounter();

	console.log(counter());
	console.log(counter());

	// -------------------------------------------------
	// イベント
	// -------------------------------------------------
	console.log("▼イベント");



	// ----------------------------------------------------------
	// 基盤の変数値
	// ----------------------------------------------------------
	console.log("navigator.userAgent:" + navigator.userAgent);
	console.log("navigator.appName:" + navigator.appName);
	console.log("navigator.appVersion:" + navigator.appVersion);




}, false);

// ここで例外（エラー）をキャッチします。
window.addEventListener("error", function(e) {
	console.log(e);
	window.status = e.message;
	alert(e.message);
}, false);
