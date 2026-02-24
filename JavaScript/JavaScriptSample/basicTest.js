// 画面ロード時のイベント処理
window.addEventListener("load", function() {

	var vals = [];
	vals.push(undefined);
	vals.push(NaN);
	vals.push(Infinity);
	vals.push(null);
	vals.push(true);
	vals.push(false);
	vals.push(0);
	vals.push(-1);
	vals.push(2.22);
	vals.push('003');
	vals.push('４');
	vals.push('abc');
	vals.push('');
	vals.push(' ');
	vals.push('　');
	vals.push(arr1);
	vals.push(arr2);
	vals.push(obj1);
	vals.push(obj2);

	// ----------------------------------------------------------
	// データ型
	// ----------------------------------------------------------
	console.log("----------------------------------------------------------");
	console.log("▼データ型");
	console.log("----------------------------------------------------------");
	console.log("----- 数値定数 -----");
	console.log("Number.NaN:" + Number.NaN);
	console.log("Number.POSITIVE_INFINITY:" + Number.POSITIVE_INFINITY);
	console.log("Number.NEGATIVE_INFINITY:" + Number.NEGATIVE_INFINITY);
	console.log("Number.MAX_VALUE:" + Number.MAX_VALUE);
	console.log("Number.MIN_VALUE:" + Number.MIN_VALUE);
	console.log("1 / 0:" + 1 / 0);
	console.log("0 / 1:" + 0 / 1);
	console.log("0 / 0:" + 0 / 0);

	console.log("0x3fa:" + 0x3fa);
	console.log("0x0a:" + 0x0a);
	console.log("3.14e-3:" + 3.14e-3);
	// ----------------------------------------------------------
	// 変数
	// ----------------------------------------------------------
	console.log("----------------------------------------------------------");
	console.log("▼変数");
	console.log("----------------------------------------------------------");
	var v1;
	var v2 = 0;
	var v3 = '';
	var v4 = null;
	var v5 = false;
	if (!v1)
		console.log("v1:" + v1);
	if (!v2)
		console.log("v2:" + v2);
	if (!v3)
		console.log("v3:" + v3);
	if (!v4)
		console.log("v4:" + v4);
	if (!v5)
		console.log("v5:" + v5);

	console.log("----- 参照型の値を変数へ代入 -----");
	// →obj1とobj2は一致
	var obj1, obj2;
	obj1 = [ '0', '1', [ 2, 3 ] ];
	obj2 = obj1;
	obj1[0] = 'a0';
	obj2[1] = 'b1';
	obj1[2][0] = 'a2';
	obj2[2][1] = 'B3';
	console.log("obj1:" + obj1);
	console.log("obj2:" + obj2);

	console.log("----- 配列の結合（shallow コピー） -----");
	// →一方の配列の変更はもう一方も同様に変更される
	var arrA = [ '0', '1', [ 2, 3 ] ];
	var arrB = [].concat(arrA);
	arrA[0] = 'a0';
	arrB[1] = 'b1';
	arrA[2][0] = 'a2';
	arrB[2][1] = 'b3';
	console.log("arrA:" + arrA);
	console.log("arrB:" + arrB);

	console.log("----- deepコピー -----");
	// →一方を変更しても、もう一方は変更されない
	var arrC = [ '0', '1', [ 2, 3 ] ];
	var arrD = JSON.parse(JSON.stringify(arrC));
	arrC[0] = 'c0';
	arrD[1] = 'd1';
	arrC[2][0] = 'c2';
	arrD[2][1] = 'd3';
	console.log("arrC:" + arrC);
	console.log("arrD:" + arrD);

	console.log("----- 型を調べる -----");
	n = 12;
	console.log("型:" + typeof (n));
	n = "12";
	console.log("型:" + typeof (n));
	n = document;
	console.log("型:" + typeof (n));
	n = true;
	console.log("型:" + typeof (n));
	n = null;
	console.log("型:" + typeof (n));
	n = undefined;
	console.log("型:" + typeof (n));

	console.log("----- グローバル関数の調査（isFinite） -----");
	// この関数を使用すると、ある数値が有限数かどうかを判定できます。isFinite 関数はその引数内の数値を調査します。
	// この関数は、引数が NaN、正の無限大、負の無限大のいずれかの場合に false を返し、それ以外は true を返します。
	for (var i = 0; i < vals.length; i++) {
		try {
			console.log("isFinite:" + vals[i] + ":" + isFinite(vals[i]));
		} catch (e) {
			console.log("NG");
		} finally {
		}
	}
	console.log("----- グローバル関数の調査（isNaN） -----");
	for (var i = 0; i < vals.length; i++) {
		try {
			console.log("isNaN:" + vals[i] + ":" + isNaN(vals[i]));
		} catch (e) {
			console.log("NG");
		} finally {
		}
	}
	console.log("----- 関数の調査（正規表現） -----");
	for (var i = 0; i < vals.length; i++) {
		try {
			if(vals[i].match( /[^0-9]/ ) === null){
				console.log("[^0-9]:" + vals[i] + ":数値");
			}else{
				console.log("[^0-9]:" + vals[i] + ":数値じゃない");
			}
		} catch (e) {
			console.log("NG:" + e.Message );
		} finally {
		}
	}

	console.log("----- 定数 -----");
	const TEISU1 = 1;
	const TEISU2 = "2";
	console.log("TEISU1:" + TEISU1);
	console.log("TEISU2:" + TEISU2);

	console.log("----- 列挙型 -----");
	var counter = {
		a: 0,
		hoge: 10,
		str: "abc"
	}
	console.log("counter length:" + Object.keys(counter).length);
	console.log("counter is " + counter.a);
	console.log("counter is " + counter["hoge"]);
	console.log("counter is " + counter.str);

	console.log("----- オブジェクト1 -----");
	var obj1 = {
		property1: 'val1',
		property2: 'val2',
		property3: 'val3'
	}
	console.log("obj1 length:" + Object.keys(obj1).length);
	console.log("obj1:" + obj1);
	console.log("obj1 property1:" + obj1.property1);
	console.log("obj1 property2:" + obj1['property2']);
	console.log("obj1 property3:" + obj1['property3']);

	console.log("----- NG -----");
	// delete obj1[property3];
	delete obj1.property3;
	console.log("obj1 property3:" + obj1.property3);

	console.log("----- オブジェクト2 -----");
	var obj2 = {};
	obj2.property1 = 'val1';
	obj2['property2'] = 'val2';

	console.log("obj2 length:" + Object.keys(obj2).length);
	for ( var p in obj2) {
		console.log("obj2:" + p + ":" + obj2[p]);
	}

	// ----------------------------------------------------------
	// 配列
	// ----------------------------------------------------------
	console.log("----------------------------------------------------------");
	console.log("▼配列");
	console.log("----------------------------------------------------------");
	// 配列1
	var arr1 = [];
	arr1[0] = 'val1';
	arr1[1] = 'val2';

	console.log("arr1:");
	for (var i = 0; i < arr1.length; i++) {
		console.log("arr1:" + arr1[i]);
	}

	// 配列2
	var arr2 = [ 10, 20, 30 ];
	console.log("arr2:" + arr2);

	// 配列3
	var arr3 = new Array();
	console.log("arr3.length:" + arr3.length);
	arr3[arr3.length] = 85;
	arr3[arr3.length] = 78;
	console.log("arr3:" + arr3);
	console.log("arr3.length:" + arr3.length);

	// 配列4
	var arr4 = new Array(5);
	console.log("arr4.length:" + arr4.length);
	arr4[0] = '00';
	arr4[2] = '02';
	for (var i = 0; i < arr4.length; i++) {
		console.log("arr4:" + arr4[i]);
	}
	console.log("arr4.length:" + arr4.length);

	// 配列5
	var arr5 = [];
	arr5['a'] = 'val1';
	arr5['b'] = 'val2';
	console.log("arr5:" + arr5);

	console.log("----- 多次元配列 -----");
	var ary = [ [ 92, 88, 64, 86 ], [ 78, 92, 96, 81 ], [ 68, 56, 84, 70 ] ];

	var ary1 = ary[1];
	var num1 = ary1[2];
	var num2 = ary[1][3];

	console.log("ary:" + ary);
	console.log("ary1:" + ary1);
	console.log("num1:" + num1);
	console.log("num2:" + num2);

	// ----------------------------------------------------------
	// 繰り返し処理
	// ----------------------------------------------------------
	/*
	 * console.log("▼繰り返し処理"); // continue文 for (var i = 0; i < 10; i++) { if (i >
	 * 5) { break; } if ((i % 2) === 0) { continue; } for (var j = 0; j < 10;
	 * j++) { if (j > 6) { continue; } if ((j % 2) === 1) { continue; }
	 * console.log(" continue文:" + i + j); } }
	 *  // ラベル付continue文 loopskip: for (i = 1; i <= 6; i++) { for (j = 1; j <=
	 * 6; j++) { if (i * j == 15) { continue loopskip; } console.log("
	 * ラベル付continue文:" + i + j); } }
	 */

	// ----------------------------------------------------------
	// 関数リテラル
	// ----------------------------------------------------------
	console.log("----------------------------------------------------------");
	console.log("▼関数リテラル");
	console.log("----------------------------------------------------------");

	var a = function(x) {
		return (x + 10);
	}(10);

	var b = function() {
		return 30;
	}();

	console.log("a:" + a);
	console.log("b:" + b);
	console.log("a + b:" + function(a, b) {
		return a + b;
	}(a, b));


	// ----------------------------------------------------------
	// 変換
	// ----------------------------------------------------------
	console.log("----------------------------------------------------------");
	console.log("▼変換");
	console.log("----------------------------------------------------------");
	var arr1 = [ 'a', 'b' ];
	var arr2 = [ 100, 200, 'a', 'b' ];
	var obj1 = {
		1: 1,
		2: 2
	};
	var obj2 = {
		1: 'a',
		2: 'b'
	};

	console.log("----- 値の確認 -----");
	for (var i = 0; i < vals.length; i++) {
		try {
			console.log("vals["+ i + "]:" + vals[i]);
		} catch (e) {
			console.log("NG");
		} finally {
		}
	}

	console.log("----- toString() -----");
	for (var i = 0; i < vals.length; i++) {
		try {
			console.log(vals[i] + '：' + vals[i].toString());
		} catch (e) {
			console.log(vals[i] + '：' + "NG");
		} finally {
		}
	}

	console.log("----- Number() -----");
	for (var i = 0; i < vals.length; i++) {
		try {
			console.log(vals[i] + '：' + Number(vals[i]));
		} catch (e) {
			console.log(vals[i] + '：' + "NG");
		} finally {
		}
	}

	console.log("----- checkBool -----");
	for (var i = 0; i < vals.length; i++) {
		try {
			console.log(vals[i] + '：' + checkBool(vals[i]));
		} catch (e) {
			console.log(vals[i] + '：' + "NG");
		} finally {
		}
	}

	function checkBool(val) {
		if (val) {
			return "true";
		} else {
			return "false";
		}
	}

	// ----------------------------------------------------------
	// JavaScript → html
	// ----------------------------------------------------------
	console.log("----- htmlに表示 -----");
	var worldString = "Hello, world";
	document.write(worldString.blink());
	document.write("<p>" + worldString.bold());
	document.write("<p>" + worldString.italics());
	document.write("<p>" + worldString.strike());
	document.write("<p>" + worldString.small());
	document.write("<P>" + worldString.big());
	document.write("<P>" + worldString.fontsize(7));
	document.writeln("<P>" + worldString.anchor("TOC"));

	// ----------------------------------------------------------
	// Stringクラス
	// ----------------------------------------------------------
	console.log("----------------------------------------------------------");
	console.log("▼Stringクラス");
	console.log("----------------------------------------------------------");

	var ary1 = new Array("Yamada", 29, "Tokyo");
	console.log(ary1);
	var ary1join = ary1.join(":");
	console.log('join1：' + ary1join);
	var ary2join = ary1.join("");
	console.log('join2：' + ary2join);
	var ary1split = ary1join.split(":");
	console.log('split：' + ary1split);

	// ----------------------------------------------------------
	// Arrayクラス
	// ----------------------------------------------------------
	console.log("----------------------------------------------------------");
	console.log("▼Arrayクラス");
	console.log("----------------------------------------------------------");

	var myFish = [ "angel", "clown", "mandarin", "surgeon" ];
	console.log("myFish: " + myFish);

	// 3番目に追加
	myFish.splice(2, 0, "drum");
	console.log("splice　追加後: " + myFish);

	// 4番目を削除
	var removed = myFish.splice(3, 1);
	console.log("splice　削除後: " + myFish);
	console.log("splice　削除アイテム: " + removed);

	// 3番目を置換
	removed = myFish.splice(2, 1, "drum2");
	console.log("splice　置換後: " + myFish);
	console.log("splice　置換されたアイテム: " + removed);

	removed = myFish.splice(0, 2, "parrot", "anemone", "blue");
	console.log("splice　複数置換後: " + myFish);
	console.log("splice　置換されたアイテム: " + removed);

	// 必要要素をコピー
	var fruits = [ "Banana", "Orange", "Lemon", "Apple", "Mango" ];
	var citrus = fruits.slice(1, 3);
	console.log("slice　元: " + fruits);
	console.log("slice　先: " + citrus);
	citrus = fruits.slice(1);
	console.log("slice　先: " + citrus);
	citrus = fruits.slice(-4);
	console.log("slice　先: " + citrus);

	var myFish = [ "angel", "clown", "mandarin", "surgeon" ];
	var popped = myFish.pop();
	console.log("pop():" + myFish);
	console.log("pop():" + popped);

	var myFish2 = [ "angel", "clown", "mandarin", "surgeon" ];
	var pushed = myFish2.push("newsurgeon");
	console.log("push():" + myFish2);
	console.log("push():" + pushed);

	// 以下は配列 (Array) の反復的なメソッド

	// filter → 真となる要素を抽出
	// map→ 全ての要素に適用
	// forEach→ 全ての要素でループ処理
	// some → 一つでも真となる要素があるかどうか
	// every → 全ての要素が真となるかどうか
	var ary = [ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 ];
	var retAry = ary.filter(function(x) {
		return x % 2 === 0
	});
	console.log("filter():" + retAry);

	var ary = [ 0, 1, 2, 3, 4, 5 ];
	var retAry = ary.map(function(x) {
		return x * 2
	});
	console.log("map():" + retAry);

	var ary = [ 0, 1, 2, 3, 4, 5 ];
	var retStr = [];
	ary.forEach(function(x) {
		retStr.push(x * 2);
	});
	console.log("forEach:" + retStr);

	var ary = [ 1, 2, 3 ];
	var retStr = '';
	ary.forEach(function(x) {
		retStr += '(' + x + ')';
	});
	console.log("forEach:" + retStr);

	var ary = [ 1, 2, 3 ];
	var retStr = '';
	ary.map(function(x) {
		retStr += '(' + x + ')';
	});
	console.log("map():" + retStr);

	// 配列に10以上の要素が含まれるかどうか
	function isBigEnough(element) {
		return (element >= 10);
	}
	// 配列に要素が4があるかどうか
	function exists4(element) {
		return (element === 4);
	}
	// 配列の長さが5以上かどうか
	function isOver5(element, index, array) {
		return (array.length >= 5);
	}
	var passed = [ 2, 5, 8, 1, 4 ].some(isBigEnough);
	console.log("some():" + passed);

	// passed は false
	passed = [ 12, 5, 8, 1, 4 ].some(isBigEnough);
	console.log("some():" + passed);
	// passed は true

	passed = [ 12, 5, 8, 1 ].some(exists4);
	console.log("some():" + passed);
	passed = [ 12, 5, 8, 1, 4 ].some(exists4);
	console.log("some():" + passed);

	passed = [ 12, 5, 8, 1, 4 ].some(isOver5);
	console.log("some():" + passed);
	passed = [ 12, 5, 8, 1 ].some(isOver5);
	console.log("some():" + passed);

	var testArray = [3, 8, 13, true, 'あいうえお', 8, 10];
	console.log("indexOf(2):" + testArray.indexOf(2));
	console.log("indexOf(8):" + testArray.indexOf(8));


	// ----------------------------------------------------------
	// RegExpクラス
	// ----------------------------------------------------------
	console.log("----------------------------------------------------------");
	console.log("▼RegExpクラス");
	console.log("----------------------------------------------------------");
	var varNo = "";
	varNo = "449";
	if (!/^[1-9]?[0-9]+$/.test(varNo) || varNo < 450) {
		console.log("RegExp:" + varNo + ":NG");
	}else{
		console.log("RegExp:" + varNo + ":OK");
	}
	varNo = "450";
	if (!/^[1-9]?[0-9]+$/.test(varNo) || varNo < 450) {
		console.log("RegExp:" + varNo + ":NG");
	}else{
		console.log("RegExp:" + varNo + ":OK");
	}
	varNo = "a";
	if (!/^[1-9]?[0-9]+$/.test(varNo) || varNo < 450) {
		console.log("RegExp:" + varNo + ":NG");
	}else{
		console.log("RegExp:" + varNo + ":OK");
	}
	varNo = "0450";
	if (!/^[1-9]?[0-9]+$/.test(varNo) || varNo < 450) {
		console.log("RegExp:" + varNo + ":NG");
	}else{
		console.log("RegExp:" + varNo + ":OK");
	}
	varNo = "9999";
	if (!/^[1-9]?[0-9]+$/.test(varNo) || varNo < 450) {
		console.log("RegExp:" + varNo + ":NG");
	}else{
		console.log("RegExp:" + varNo + ":OK");
	}

	// ----------------------------------------------------------
	// 指定された Number オブジェクトを表す 文字列を返します
	// ----------------------------------------------------------
	console.log("----------------------------------------------------------");
	console.log("▼toString");
	console.log("----------------------------------------------------------");

	var count = 10;
	console.log(count.toString());    // '10' を表示します。
	console.log((17).toString());     // '17' を表示します。

	var x = 6;
	console.log(x.toString(2));       // '110' を表示します。
	console.log((254).toString(16));  // 'fe' を表示します。

	console.log((-10).toString(2));   // '-1010' を表示します。
	console.log((-0xff).toString(2)); // '-11111111' を表示します。

	console.log((32767).toString(2));     // '111111111111111' を表示します。
	console.log((-32768).toString(2));     // '-1000000000000000' を表示します。

	console.log((32767).toString(2).substring(1, 1));     // '' を表示します。
	console.log((32767).toString(2).substring(1, 2));     // '' を表示します。
	console.log((32767).toString(2).substring(0, 3));     // '' を表示します。


	console.log("abcdefg".substring(1, 3));     // '' を表示します。
	console.log("abcdefg".substring(1));     // '' を表示します。
	console.log("abcdefg".substr(1, 1));     // '' を表示します。
	console.log("abcdefg".substr(1));     // '' を表示します。

}, false);

// ここで例外（エラー）をキャッチします。
window.addEventListener("error", function(e) {
	console.log(e);
	window.status = e.message;
	alert(e.message);
}, false);
