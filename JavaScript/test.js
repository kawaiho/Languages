function parseTest(){

	var val1;
	console.log(parseFloatOrg(val1));
	console.log(parseFloatOrg("10.55"));
	console.log(parseFloatOrg("10.54"));
	console.log(parseFloatOrg("10.99991"));
	console.log(parseFloatOrg("0.8888"));
	console.log(parseFloatOrg("0"));
}

function dateTest2(){

/*	var date = new Date("Thu, 06 Sep 2012 00:00:00 +0900");
	date.getTimezoneOffset(); // -540 (540分=9時間で +0900 のこと)
	console.log( "date:" + date);

	var today = new Date();
	console.log( "today:" + today);
	today.getTimezoneOffset(); // -540 (540分=9時間で +0900 のこと)
	console.log( "today:" + today);

	var servDt = "2015/06/24 07:17:29";
	servDt.getTimezoneOffset(); // -540 (540分=9時間で +0900 のこと)
	console.log( "servDt:" + servDt);


	// UTC文字列から日付オブジェクトを生成
	var utcDate = new Date("Wed, 30 Jun 2004 10:35:16 UTC");
	console.log( "utcDate:" + utcDate);
	// UTC → JST 変換
	var jst = utcDate.toLocaleString();
	console.log( "jst:" + jst);

	var jisa = (new Date()).getTimezoneOffset();
	console.log( "jisa:" + jisa);
*/
/*	var jstDate2 = utcDate2.setMinutes(jisa);
	var jstDate3 = utcDate2.setMinutes(10);
*/
	var gloDate = comDateParse("2015/06/24 07:17:29", "yyyy/MM/dd HH:mm:ss");
	var locDate = cnvDateGlobToLoc(gloDate);
	var gloDate2 = cnvDateLocToGlob(locDate);
	console.log( "gloDate:" + gloDate);
	console.log( "locDate:" + locDate);
	console.log( "gloDate2:" + gloDate2);

}

function dateTimeStr2dateJST(dateStr,timeStr){
    var d = new Date(dateStr + ' ' + timeStr);
    d.setTime(d.getTime() + 32400000); // 1000 * 60 * 60 * 9(hour)
    return d;
}

// 消費量データの種類
var DataType = {
		Power : 1,
		Gas1  : 2,
		Gas2  : 3,
		Gas3  : 4
	};

var sol = [];
var sol2 = [];

function typeTest(){

/*	for (var i = 1; i <= DataType.length; i++) {
		console.log( "i:" + i);
	}
*/
	for(var j in DataType){
		console.log( "key:" + j);
		console.log( "val:" + DataType[j]);
	}

	// 初期化
	for(var j in DataType){
		sol[DataType[j]] = [];
		sol2[j] = [];
	}

	// 値の設定
	for(var j in DataType){
		for (var i = 1; i <= 5; i++) {
			sol[DataType[j]].push(i*10);
			sol2[j].push(i*10);
		}
	}

	// 値の確認
	for(var j in DataType){
		for (var i = 0; i < sol[DataType[j]].length; i++) {
			console.log( "1:" + sol[DataType[j]][i]);
		}
		console.log( "2:" + sol2[j]);
		for (var i = 0; i < sol2[j].length; i++) {
			console.log( "2:" + sol2[j][i]);
		}
	}
}


function dateTest(){
	var today = new Date();
	var ystd;
	var prevDay;

	today = comDateParse("2015/02/01", "yyyy/MM/dd");
	ystd = new Date(today.getTime());
	ystd.setDate(today.getDate() - 1);
	prevDay = new Date(today.getTime());
	prevDay.setMonth(today.getMonth() - 1);

	outputLog(today);

	outputLog(comDateFormat(today, "yyyy/MM/dd"));
/*	outputLog(comDateFormat(today, "yyyyMMdd"));
	outputLog(comDateFormat(today, "yyyy"));
	outputLog(comDateFormat(today, "yyyy/MM"));
	outputLog(comDateFormat(today, "yyyyMM"));
*/
	outputLog(comDateFormat(ystd, "yyyyMMdd"));

/*	outputLog(comDateFormat(prevDay, "yyyyMM"));
	outputLog(comDateFormat(prevDay, "yyyy/MM"));
*/
	outputLog(comDateFormat(prevDay, "yyyy/MM/dd"));
}

function outputLog(str){
	console.log( ":" + str);
}

function ArrayTest2(){

	var ar = new Array();
	ar.push({date:"20150623", val:"023"});
	ar.push({date:"20150605", val:"005"});
	ar.push({date:"20150601", val:"001"});
	ar.push({date:"20150603", val:"003"});

	for (var key in ar) {
		console.log( ar[key] );
	}

	var endDay = getMonthEndDay("2015","06");
	var tmpDate = "";

	for (var j = 1; j <= endDay; j++) {
		tmpDate = "201506" + ("0" + j).slice(-2);
		// hasOwnPropertyだとfalseになってしまうので自作
//		if(ar.hasOwnProperty(tmpDate))){
		if(!(existsKey(ar, tmpDate))){
			ar.push({date:tmpDate, val:"0"});
		}
	}

	ar.sort(function(a, b) {return a["date"] > b["date"] ? 1 : -1;});

	// 配列数分ループして値を表示する
	for (var key in ar) {
		console.log(ar[key] );
	}

}

function defineTest()
{

	var a;
	var b = "";
	var c = [];

	if(!a){
		console.log( "!a" );
	}else{
		console.log( "a" );
	}
	if(!b){
		console.log( "!b" );
	}else{
		console.log( "b" );
	}
	if(!c){
		console.log( "!c" );
	}else{
		console.log( "c" );
	}
	console.log( c.length );


}

function DateTest(){

	var jsSec = "";
	var jsY = "";
	var jsM = "";
	var jsD = "";
	var jsYM = "";
	var jsYMD = "";
	var now = new Date();
	var nowY = now.getFullYear();
	var nowM = ("0" + (now.getMonth() + 1)).slice(-2);
	var nowD = ("0" + (now.getDate())).slice(-2);
	var nowYM = nowY + nowM;
	var nowYMD = nowYM + nowD;
	var ystd = new Date();
	var ystdY = "";
	var ystdM = "";
	var ystdD = "";
	var ystdYM = "";
	var ystdYMD = "";
	var ystd = new Date();
	ystd.setDate(now.getDate() - Number(1));
	ystdY = ystd.getFullYear();
	ystdM = ("0" + (ystd.getMonth() + 1)).slice(-2);
	ystdD = ("0" + (ystd.getDate())).slice(-2);
	ystdYM = ystdY + ystdM;
	ystdYMD = ystdYM + ystdD;

	console.log( nowY );
	console.log( nowM );
	console.log( nowD );
	console.log( nowYM );
	console.log( ystdYM );

    var jsDate = new Date("2015/06/21 07:25:08")
	var jsY = jsDate.getFullYear();
	var jsM = ("0" + (jsDate.getMonth() + 1)).slice(-2);
	var jsD = ("0" + (jsDate.getDate())).slice(-2);
	var jsYM = jsY + jsM;
	var jsYMD = jsYM + jsD;
	console.log( jsY );
	console.log( jsM );
	console.log( jsD );
	console.log( jsYM );

	if ( jsYMD != ystdYMD ) {
		console.log( "昨日でない" );
	} else {
		console.log( "昨日である" );
	}

	if ( jsYMD != nowYMD ) {
		console.log( "今日でない" );
	} else {
		console.log( "今日である" );
	}

}
var todaySol = [];
var todaySum = [];
var yesterdaySol = [];
var yesterdaySum = [];
var thisMonthSol = [];
var thisMonthSum = [];
var lastMonthSol = [];
var lastMonthSum = [];

function ArrayTest(){

/*	// 空の配列を生成する
	var hairetsu = [];

	// 配列の最後に要素を追加する
	// 結果、"値1"、"値2"、"値3"の要素を持った配列になる
	hairetsu.push("値1");
	hairetsu.push("値2");
	hairetsu.push("値3");
*/
	var pwrTodaySol = [];
	var pwrTodaySum = [];
	var pwrYesterdaySol = [];
	var pwrYesterdaySum = [];
	var pwrThisMonthSol = [];
	var pwrThisMonthSum = [];
	var pwrLastMonthSol = [];
	var pwrLastMonthSum = [];
	var gs1TodaySol = [];
	var gs1TodaySum = [];
	var gs1YesterdaySol = [];
	var gs1YesterdaySum = [];
	var gs1ThisMonthSol = [];
	var gs1ThisMonthSum = [];
	var gs1LastMonthSol = [];
	var gs1LastMonthSum = [];
	var gs2TodaySol = [];
	var gs2TodaySum = [];
	var gs2YesterdaySol = [];
	var gs2YesterdaySum = [];
	var gs2ThisMonthSol = [];
	var gs2ThisMonthSum = [];
	var gs2LastMonthSol = [];
	var gs2LastMonthSum = [];
	var gs3TodaySol = [];
	var gs3TodaySum = [];
	var gs3YesterdaySol = [];
	var gs3YesterdaySum = [];
	var gs3ThisMonthSol = [];
	var gs3ThisMonthSum = [];
	var gs3LastMonthSol = [];
	var gs3LastMonthSum = [];

	pwrTodaySol.push(1.1);
	pwrTodaySum.push(pwrTodaySol[pwrTodaySol.length - 1]);

	pwrTodaySol.push(2.2);
	pwrTodaySum.push(pwrTodaySol[pwrTodaySol.length - 1] + pwrTodaySum[pwrTodaySum.length - 1]);

	pwrTodaySol.push(3.3);
	pwrTodaySum.push(pwrTodaySol[pwrTodaySol.length - 1] + pwrTodaySum[pwrTodaySum.length - 1]);

	todaySol.power = pwrTodaySol;
	todaySum.power = pwrTodaySum;

	console.log( "pwrTodaySol" );
	for (var i = 0; i < todaySol.power.length; i++) {
		console.log( todaySol.power[i] );
		console.log( todaySum.power[i] );
	}

/*	console.log( "powTodayData" );
	for (var i = 0; i < powTodayData.length; i++) {
		console.log( powTodayData[i] );
	}

	console.log( "todayData" );

	temp = todayData[1];
	temp2 = todayData[3];

	for (var i = 0; i < temp.length; i++) {
		console.log( temp[i] );
	}
	for (var i = 0; i < temp2.length; i++) {
		console.log( temp2[i] );
	}
*/
}
function Plus(plus1, plus2){
	var res;
	if(plus1 == "" || plus2 == ""){
		return;
	}else{
		res = plus1+plus2;

		// 引数にコンソールに出力したいメッセーを渡す
		console.log( res );
		return res;
	}
}

function Minus(plus1, plus2){
	if(plus1 == "" || plus2 == ""){
		return;
	}else{
		return plus1 - plus2;
	}
}

