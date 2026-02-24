var APP_MESSAGE_JSON = {
	"mel000000" : "***** 画面共通 *****"
}
/**
 * アプリメッセージ取得
 *
 * @param errorId
 * @param errorMsg
 * @returns
 */
function getAppMessage(messageId) {
	var message = APP_MESSAGE_JSON[messageId];
	if (!message) {
		throw new Error("Not found messageId." + messageId);
	}
	return message;
}

