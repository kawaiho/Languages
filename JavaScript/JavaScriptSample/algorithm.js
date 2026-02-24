// 画面ロード時のイベント処理
window.addEventListener("load", function() {

	// ----------------------------------------------------------
	//
	// ----------------------------------------------------------

	// 取込オブジェクト
	function inObj(mainNo, subNo, val) {
		this.mainNo = mainNo;
		this.subNo = subNo;
		this.val = val;
	}

	// 出力オブジェクト
	function outObj() {
		this.mainNo = '';
		this.subNo1List = [];
		this.subNo2List = [];
	}

	var inObjList = [];
	var outDataList = [];
	var outData = new outObj();
	var subList = [];
	var isFirst, isLast, isMainLast, isSubLast;

	// 取込データのテストデータ作成
	inObjList.push(new inObj(1, 1, 'v01'));
	inObjList.push(new inObj(1, 1, 'v02'));
	inObjList.push(new inObj(1, 2, 'v03'));
	inObjList.push(new inObj(1, 2, 'v04'));
	inObjList.push(new inObj(1, 2, 'v05'));
	inObjList.push(new inObj(2, 1, 'v06'));
	inObjList.push(new inObj(2, 1, 'v07'));
	inObjList.push(new inObj(2, 2, 'v08'));
	inObjList.push(new inObj(3, 2, 'v09'));
	inObjList.push(new inObj(4, 1, 'v10'));
	inObjList.push(new inObj(4, 1, 'v11'));

	// 最終形データ作成
	for ( var i in inObjList) {

		isFirst = false;
		isLast = false;
		isMainLast = false;
		isSubLast = false;

		if (i == 0) {
			isFirst = true;
		}
		if (Number(i) === inObjList.length - 1) {
			isLast = true;
			isMainLast = true;
			isSubLast = true;
		} else {
			if (inObjList[i].mainNo != inObjList[1 + Number(i)].mainNo) {
				isMainLast = true;
				isSubLast = true;
			}else if (inObjList[i].subNo != inObjList[1 + Number(i)].subNo) {
				isSubLast = true;
			}
		}
		console.log(inObjList[i].val + '：' + Number(isFirst) + Number(isMainLast) + Number(isSubLast) + Number(isLast));

		subList.push(inObjList[i].val);

		if (isFirst) {
			outData.mainNo = inObjList[i].mainNo;
		}

		if (isSubLast) {
			// サブ№の最後
			if (inObjList[i].subNo == 1) {
				outData.subNo1List = subList;
			} else {
				outData.subNo2List = subList;
			}
			subList = new Array();

			if (isMainLast) {
				outDataList.push(outData);
				if (!isLast) {
					outData = new outObj();
					outData.mainNo = inObjList[1 + Number(i)].mainNo;
				}
			}
		}
	}

	// 最終形データの確認
	for ( var i in outDataList) {
		console.log(outDataList[i]);
	}

}, false);

// ここで例外（エラー）をキャッチします。
window.addEventListener("error", function(e) {
	console.log(e);
	window.status = e.message;
	alert(e.message);
}, false);
