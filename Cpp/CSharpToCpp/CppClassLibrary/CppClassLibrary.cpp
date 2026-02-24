// これは メイン DLL ファイルです。

#include "stdafx.h"
#include <iostream>
#include "CppClassLibrary.h"
using namespace std;

#ifdef __cplusplus
extern "C" {
#endif

// 外部参照関数定義

	// 下記の宣言を使用する場合、defファイルにEXPORTSの宣言が必要
	int __stdcall Plus(int int1, int int2);

	// 下記の宣言を使用する場合、defファイルでの宣言は不要
	__declspec(dllexport) bool Combine(char* buf, const char * c1, const char * c2);
	__declspec(dllexport) bool GetString(char* buf1);
	__declspec(dllexport) bool GetWideString(wchar_t* buf1, wchar_t* buf2);
	__declspec(dllexport) int* GetIntPtr(int length);
	__declspec(dllexport) void SetIntPtr(int* arr, int length);

//---------------------------------------------------------------
// 加算
//---------------------------------------------------------------
int __stdcall Plus(int int1, int int2)
{
	int res = 0;
	res = int1 + int2;

	cout << "int1:" << int1 << endl;
	cout << "int2:" << int2 << endl;
	cout << "Plus:" << res << endl;
	return res;
}

//---------------------------------------------------------------
// 文字列の結合
//---------------------------------------------------------------
bool Combine(char* buf, const char * c1, const char * c2)
{
	// bufの初期化
	buf[strlen(c1)+ strlen(c2)] = {};

	for (size_t i = 0; i < strlen(c1); i++)
	{
		buf[i] = c1[i];
	}
	for (size_t i = 0; i < strlen(c2); i++)
	{
		buf[i + strlen(c1)] = c2[i];
	}

	cout << c1 << endl;
	cout << c2 << endl;
	cout << "Combine:" << buf << endl;

	return true;
}

//---------------------------------------------------------------
// 文字列の取得
//---------------------------------------------------------------
bool GetString(char* buf1)
{
	const char * c1 = "abc";

	// bufの初期化
	buf1[strlen(c1)] = {};

	for (size_t i = 0; i < strlen(c1); i++)
	{
		buf1[i] = c1[i];
	}

	return true;
}

//---------------------------------------------------------------
// 全角文字列の取得
//---------------------------------------------------------------
bool GetWideString(wchar_t* buf1, wchar_t* buf2) {
	const wchar_t * c1 = L"a1*$#&%";
	const wchar_t * c2 = L"あ全角１＊";

	// bufの初期化
	buf1[wcslen(c1)] = {};
	buf2[wcslen(c2)] = {};

	for (size_t i = 0; i < wcslen(c1); i++)
	{
		buf1[i] = c1[i];
	}
	for (size_t i = 0; i < wcslen(c2); i++)
	{
		buf2[i] = c2[i];
	}

	return true;
}

//---------------------------------------------------------------
// 配列を作成して、そのポインタを返す
//---------------------------------------------------------------
int* GetIntPtr(int length) {
	int* arr = new int[length];

	for (int i = 0; i < length; i++) {
		arr[i] = (i + 1) * 10;
	}

	return arr;
}

//---------------------------------------------------------------
// 引数のポインタに値を設定する
//---------------------------------------------------------------
void SetIntPtr(int* arr, int length) {
	for (int i = 0; i < length; i++) {
		arr[i] = (i + 1) * 10;
	}
}

//---------------------------------------------------------------
// コールバックのテスト
//---------------------------------------------------------------
int CallBackTest(wchar_t* start_message, CallbackFunctionPtr callback) {
	_wsetlocale(LC_ALL, L"");

	int res = 0;

	wprintf(L"%s", start_message);

	res = callback(L"C++でセット１");
	cout << "res:" << res << endl;

	res = callback(L"C++でセット２");
	cout << "res:" << res << endl;

	return 0;
}
#ifdef __cplusplus
}
#endif
