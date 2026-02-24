//----------------------------------------------------------
//文字列操作系
//----------------------------------------------------------
/**
 * 関数の引数用に適切な値にして返します。
 *
 * @method convForArg
 * @param {String} val
 * @param {String} isOptional（省略可能なら1、不可なら0）
 * @return {Boolean} 数値
 */
function convForArg(val, isOptional) {
	if (val === "") {
		if (isOptional) {
			return undefined;
		} else {
			return "";
		}
	} else {
		var num = Number(val);
		if (isNaN(num) == true) {
			return val;
		} else {
			return num;
		}
	}
}

/**
 * ゼロパディングを行います
 *
 * @method padZero
 * @param {String} value（対象文字列）
 * @param {数値} length（変換後の文字列の長さ）
 * @return {String} result(ゼロ埋めされた文字列)
 */
function padZero(value, length) {
	var val = '';
	if (value) {
		val = value;
	}

	if (length > 0) {
		return new Array(length - ('' + val).length + 1).join('0') + val;
	} else {
		return value;
	}
}

/**
 * 指定文字列で囲みます
 *
 * @method enclose
 * @param {stirng} 対象文字列
 * @param {stirng} 囲む文字列
 * @return {stirng} 加工文字列
 */
function enclose(target, str) {
	if (typeof (target) == 'string') {
		return str + target + str;
	} else if (typeof (target) == 'Number') {
		return target;
	} else {
		return str + target + str;
	}
}

//----------------------------------------------------------
//数学系
//----------------------------------------------------------
/**
 * 四捨五入します
 *
 * @method roundOrg
 * @param {数値} val（対象）
 * @param {数値} precision（小数の第？位）
 * @return {数値} result(四捨五入された数値)
 */
function roundOrg(val, precision) {
	digit = Math.pow(10, precision);

	//四捨五入したい数字に digit を掛けて小数点を移動
	val = val * digit;

	//roundを使って四捨五入
	val = Math.round(val);

	//移動させた小数点を digit で割ることでもとに戻す
	val = val / digit;

	return val;
}

//----------------------------------------------------------
//日付系
//----------------------------------------------------------
/**
 * 年月を指定して月末日を求めます
 *
 * @method getMonthEndDate
 * @param {String} year
 * @param {String} month
 * @return {Date} Returns monthEndDate(月末日)
 */
function getMonthEndDate(year, month) {
	//日付を0にすると前月の末日を指定したことになります
	//指定月の翌月の0日を取得して末日を求めます
	//そのため、ここでは month - 1 は行いません
	var monthEndDate = new Date(year, month, 0);
	return monthEndDate;
}

//----------------------------------------------------------
//変換系
//----------------------------------------------------------
/**
 * 数値に変換します
 * ・対象文字列が数字でない場合はゼロを返します
 *
 * @method toNumber
 * @param {String} val（対象文字列）
 * @return {数値} ans(変換された数値)
 */
function toNumber(val) {
	var ans = parseFloat(val);

	if (isNaN(ans)) {
		ans = 0;
	}

	return ans;
}
/**
 * 日付オブジェクトから文字列に変換します
 *
 * @method convertDateToString
 * @param {Date} date（日付オブジェクト）
 * @param {String} format（例．yyyy/MM/dd）
 * @return {String} Returns result(日付文字列)
 */
function convertDateToString(date, format) {

	var result = format;

	var f;
	var rep;

	var yobi = new Array('日', '月', '火', '水', '木', '金', '土');

	f = 'yyyy';
	if (result.indexOf(f) > -1) {
		rep = date.getFullYear();
		result = result.replace(/yyyy/, rep);
	}

	f = 'MM';
	if (result.indexOf(f) > -1) {
		rep = padZero(date.getMonth() + 1, 2);
		result = result.replace(/MM/, rep);
	}

	f = 'ddd';
	if (result.indexOf(f) > -1) {
		rep = yobi[date.getDay()];
		result = result.replace(/ddd/, rep);
	}

	f = 'dd';
	if (result.indexOf(f) > -1) {
		rep = padZero(date.getDate(), 2);
		result = result.replace(/dd/, rep);
	}

	f = 'HH';
	if (result.indexOf(f) > -1) {
		rep = padZero(date.getHours(), 2);
		result = result.replace(/HH/, rep);
	}

	f = 'mm';
	if (result.indexOf(f) > -1) {
		rep = padZero(date.getMinutes(), 2);
		result = result.replace(/mm/, rep);
	}

	f = 'ss';
	if (result.indexOf(f) > -1) {
		rep = padZero(date.getSeconds(), 2);
		result = result.replace(/ss/, rep);
	}

	f = 'fff';
	if (result.indexOf(f) > -1) {
		rep = padZero(date.getMilliseconds(), 3);
		result = result.replace(/fff/, rep);
	}

	return result;

}

/**
 * 文字列から日付オブジェクトに変換します
 *
 * @method convertToDate
 * @param {String} date（日付を表す文字列）
 * @param {String} format（例．yyyy/MM/dd）
 * @return {String} Returns result(変換後の日付オブジェクト)
 */
function convertStringToDate(date, format) {

	var year = 1990;
	var month = 01;
	var day = 01;
	var hour = 00;
	var minute = 00;
	var second = 00;
	var millisecond = 000;

	var f;
	var idx;

	f = 'yyyy';
	idx = format.indexOf(f);
	if (idx > -1) {
		year = date.substr(idx, f.length);
	}

	f = 'MM';
	idx = format.indexOf(f);
	if (idx > -1) {
		month = parseInt(date.substr(idx, f.length), 10) - 1;
	}

	f = 'dd';
	idx = format.indexOf(f);
	if (idx > -1) {
		day = date.substr(idx, f.length);
	}

	f = 'HH';
	idx = format.indexOf(f);
	if (idx > -1) {
		hour = date.substr(idx, f.length);
	}

	f = 'mm';
	idx = format.indexOf(f);
	if (idx > -1) {
		minute = date.substr(idx, f.length);
	}

	f = 'ss';
	idx = format.indexOf(f);
	if (idx > -1) {
		second = date.substr(idx, f.length);
	}

	f = 'fff';
	idx = format.indexOf(f);
	if (idx > -1) {
		millisecond = date.substr(idx, f.length);
	}

	var result = new Date(year, month, day, hour, minute, second, millisecond);

	return result;
}

//----------------------------------------------------------
//真偽チェック
//----------------------------------------------------------
/**
 * 数値かどうかのチェックをします
 *
 * @method isNumber
 * @param {x} 値
 * @return {bool} 数値ならtrue, 数値でなければfalse
 */
function isNumber(x) {
	if (typeof (x) != 'number' && typeof (x) != 'string')
		return false;
	else
		return (x == parseFloat(x) && isFinite(x));
}

/**
 * 整数かどうかのチェックをします
 *
 * @method isInteger
 * @param {x} 値
 * @return {bool} 整数ならtrue, 整数でなければfalse
 */
function isInteger(x) {
	var ret;

	if (typeof (x) != 'number' && typeof (x) != 'string'){
		ret = false;
	}else if(x == parseFloat(x) && isFinite(x)){
		if(/\./.test(x)){
			ret = false;
		}else{
			ret = true;
		}
	}
	return ret;
}

//----------------------------------------------------------
//メタ情報
//----------------------------------------------------------
/**
 * 関数（クラス）の存在チェックをします
 *
 * @method existsFunction
 * @param {stirng} クラス名
 * @return {bool} 存在すればtrue, 存在しなければfalse
 */
function existsFunction(funcName) {
	var cmd = '';
	var exists = '';

	cmd += 'if (typeof ' + funcName + ' == "function") {';
	cmd += ' exists = "1";';
	cmd += '} else {';
	cmd += ' exists = "0";';
	cmd += '}';

	eval(cmd);

	if (exists === "0") {
		return false;
	} else {
		return true;
	}
}

/**
 * 引数名リストを取得します
 *
 * @method getParamNames
 * @param {stirng} メソッド名
 * @return {配列} 引数名リスト
 */
function getParamNames(funcName) {
	var cmd = "";
	var params;

	cmd = "params = getParameters(" + funcName + ");";
	eval(cmd);

	return params;
}
function getParameters(func) {
	var source = func.toString().replace(/\/\/.*$|\/\*[\s\S]*?\*\/|\s/gm, '');
	var params = source.match(/\((.*?)\)/)[1].split(',');
	if (params.length === 1 && params[0] === '')
		return [];
	return params;
}
