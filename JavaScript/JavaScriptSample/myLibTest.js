// 画面ロード時のイベント処理
window.addEventListener("load", function() {

	var arr1 = [ '10', '11', [ 120, 121 ] ];
	var obj1 = [ '10', '11', [ 120, 121 ] ];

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
	vals.push(-0.5);
	vals.push('003');
	vals.push('４');
	vals.push('abc');
	vals.push('');
	vals.push(' ');
	vals.push('　');
	vals.push(arr1);
	vals.push(obj1);

	//----------------------------------------------------------
	//文字列操作系
	//----------------------------------------------------------
	// 関数の引数用に適切な値にして返します
	console.log("▼convForArg");
	console.log(typeof(convForArg(1, 1)) + ", " + convForArg(1, 1));
	console.log(typeof(convForArg('2', 1)) + ", " + convForArg('2', 1));
	console.log(typeof(convForArg('３', 1)) + ", " + convForArg('３', 1));
	console.log(convForArg('', 1));
	console.log(convForArg('', 0));

	// ゼロパディングを行います
	console.log("▼padZero");
	console.log(padZero(1, 3));
	console.log(padZero('2', 3));
	console.log(padZero('a', 3));
	console.log(padZero(true, 3));
	console.log(padZero(Number.NaN, 3));
	console.log(padZero('', 3));
	console.log(padZero(null, 3));
	console.log(padZero(undefined, 3));
	console.log(padZero(1, -3));

	// 指定文字列で囲みます
	console.log("▼enclose");
	console.log(enclose('abc', '"'));
	console.log(enclose('abc', "'"));
	console.log(enclose('abc', "0"));
	console.log(enclose('abc', ""));

	//----------------------------------------------------------
	//数学系
	//----------------------------------------------------------
	// 四捨五入します
	console.log("▼roundOrg");
	console.log(roundOrg(1.45, 1));
	console.log(roundOrg(1.45, 2));
	console.log(roundOrg(1.45, 0));
	console.log(roundOrg(1.45, -1));

	//----------------------------------------------------------
	//日付系
	//----------------------------------------------------------
	console.log("▼getMonthEndDate");
	console.log(getMonthEndDate(2015, 8));
	console.log(getMonthEndDate(2015, 7));
	console.log(getMonthEndDate(2015, 2));
	console.log(getMonthEndDate(2016, 2));

	//----------------------------------------------------------
	//変換系
	//----------------------------------------------------------
	// 数値に変換します
	console.log("▼Number");
	console.log(Number(1));
	console.log(Number('2'));
	console.log(Number('a'));
	console.log(Number(false));
	console.log(Number(undefined));
	console.log(Number(Number.NaN));
	console.log(Number(null));

	console.log("▼isNaN");
	console.log(isNaN(1));
	console.log(isNaN('2'));
	console.log(isNaN('a'));
	console.log(isNaN(false));
	console.log(isNaN(undefined));
	console.log(isNaN(Number.NaN));
	console.log(isNaN(null));

	console.log("▼toNumber");
	console.log(toNumber(1));
	console.log(toNumber('2'));
	console.log(toNumber('a'));
	console.log(toNumber(false));
	console.log(toNumber(undefined));
	console.log(toNumber(Number.NaN));
	console.log(toNumber(null));

	console.log("▼convertDateToString");
	var today = new Date();
	console.log(convertDateToString(today, "yyyy/MM/dd"));
	console.log(convertDateToString(today, "HH:mm:ss fff"));
	console.log(convertDateToString(today, "yyyy"));
	console.log(convertDateToString(today, "MM"));
	console.log(convertDateToString(today, "dd"));
	console.log(convertDateToString(today, "ddd"));

	console.log("▼convertStringToDate");
	var dateStr = '2015/08/01 13:17:15 545';
	console.log(convertStringToDate(dateStr, "yyyy/MM/dd HH:mm:ss fff"));
	console.log(convertStringToDate(dateStr, "yyyy/MM/dd"));
	console.log(convertStringToDate(dateStr, "yyyy"));

	//----------------------------------------------------------
	//真偽チェック
	//----------------------------------------------------------
	console.log("▼isNumber");
	for (var i = 0; i < vals.length; i++) {
		try {
			if(isNumber(vals[i])){
				console.log("isNumber:" + vals[i] + ":数値");
			}else{
				console.log("isNumber:" + vals[i] + ":数値じゃない");
			}
		} catch (e) {
			console.log("NG:" + e.Message );
		} finally {
		}
	}

	console.log("▼isInteger");
	for (var i = 0; i < vals.length; i++) {
		try {
			if(isInteger(vals[i])){
				console.log("isInteger:" + vals[i] + ":整数");
			}else{
				console.log("isInteger:" + vals[i] + ":整数じゃない");
			}
		} catch (e) {
			console.log("NG:" + e.Message );
		} finally {
		}
	}

	//----------------------------------------------------------
	//メタ情報
	//----------------------------------------------------------
	console.log("▼existsFunction");
	console.log(existsFunction("NcCommonVarReader"));
	console.log(existsFunction("convForArg"));

	console.log("▼getParamNames");
	console.log(getParamNames("convForArg"));

}, false);

// ここで例外（エラー）をキャッチします。
window.addEventListener("error", function(e) {
	console.log(e);
	window.status = e.message;
	alert(e.message);
}, false);
