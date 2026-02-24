var APP_MESSAGE_JSON = {
	"mel060009" : "※期間未指定の場合は最新データを最大1000件まで表示します。" +"<br>" +
					"　期間指定有りの場合は開始日から最大1000件まで表示します。"
}


function getAppMessage(messageId) {
	var message = APP_MESSAGE_JSON[messageId];
	if (!message) {
		throw new Error("Not found messageId." + messageId);
	}
	return message;
}

document.write("<script type='text/javascript' src='common.js'><\/script>");
WScript.Echo(getAppMessage("mel060009"));
