// 画面ロード時のイベント処理
window.addEventListener("load", function() {

	// ----------------------------------------------------------
	// 書き方
	// ----------------------------------------------------------
	// パターン1
	jQuery(function($) {
		$("#color_div1").css("border", "1px solid red");
	});

	// パターン2
	$(document).ready(function($) {
		$("#color_div2").css("border", "1px solid blue");
	});

	// パターン3
	$(function($) {
		$("#color_div3").css("border", "1px solid green");
	});

	// ----------------------------------------------------------
	// .html()、.text()
	// ----------------------------------------------------------
	// 取得
	$("#get_htmltext").on("click", function() {
		var ret1 = $("li").html();
		var ret2 = $("li").text();
		alert(ret1);
		alert(ret2);
	});
	// 設定
	$("#set_htmltext").on("click", function() {
		$("#taro").html("<span style='color:red'>のび太</span>");
		$("#jiro").text("<span style='color:blue'>スネ夫</span>");
	});


	// ----------------------------------------------------------
	// .val()
	// ----------------------------------------------------------
	// name="rdo" のラジオボタンのチェックされている値を取得します。
	// 何もチェックされていなければ、undefinedが返ります。
	// 取得
	$("#get_check").on("click", function() {
		var ret = $("input[type=radio][name=rdo]:checked").val();

		// これで選択されているチェックボックスの値が、配列でarr_chkに格納されます。
		// セレクター部分は、適宜書き換えて下さい。
		var arr_chk = $("input[type=checkbox][name=chk]:checked").map(function() {
			return $(this).val();
		}).toArray();

		alert(ret);
		alert(arr_chk);

	});

	// 設定
	$("#set_check").on("click", function() {
		$("#name").val("太郎です");
		$("#naiyo").val("内容です");
		$("#select_one").val("cc");
		$("#select_multi").val(["yy", "zz"]);
		$("input[type=radio][name=rdo]").val(["い"]);
		$("input[type=checkbox][name=chk]").val(["か", "き"]);
	});


	// ----------------------------------------------------------
	// セレクトボックス
	// ----------------------------------------------------------
	// 取得
	$("#get_val").on("click", function() {
		var ret = $("#myselect").val();
		alert(ret);
	});

	// 選択しているセレクトボックスのテキストを取得（おまけ）
	$("#get_text").on("click", function() {
		var ret = $("#myselect option:selected").text();
		alert(ret);
	});

	// ----------------------------------------------------------
	// 削除
	// ----------------------------------------------------------
	$("#del").on("click", function() {
		$(".apple").remove();
	});
	// ----------------------------------------------------------
	// 空にする
	// ----------------------------------------------------------
	$("#empty").on("click", function() {
		$(".banana").empty();
	});
	// ----------------------------------------------------------
	// クローン（コピー）
	// ----------------------------------------------------------
	$("#clone").on("click", function() {
		$(".grape").clone().appendTo("ul");
	});

}, false);

// ここで例外（エラー）をキャッチします。
window.addEventListener("error", function(e) {
	console.log(e);
	window.status = e.message;
	alert(e.message);
}, false);
