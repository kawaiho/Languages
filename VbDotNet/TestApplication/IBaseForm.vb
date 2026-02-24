Public Interface IBaseForm

    '戻った時にロードするフォーム
    Property ToBackForm() As Form
    '戻った時のアクティブコントロール
    Property FirstControl() As Control

End Interface
