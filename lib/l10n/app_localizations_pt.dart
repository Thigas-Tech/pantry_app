// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'App Despensa';

  @override
  String get homeTab => 'Despensa';

  @override
  String get scanTab => 'Ler código';

  @override
  String get shoppingTab => 'Compras';

  @override
  String get settingsTab => 'Ajustes';

  @override
  String get expired => 'Vencido';

  @override
  String get expiringSoon => 'Vence em breve';

  @override
  String get good => 'Bom';

  @override
  String get emptyPantryTitle => 'Sua despensa está vazia';

  @override
  String get emptyPantrySubtitle =>
      'Leia um código de barras ou adicione um produto manualmente para começar.';

  @override
  String get scanProduct => 'Ler um produto';

  @override
  String get scanHint => 'Aponte a câmera para o código de barras';

  @override
  String get manualEntry => 'Inserir manualmente';

  @override
  String get searchHint => 'Buscar produtos...';

  @override
  String get productDetail => 'Detalhes do produto';

  @override
  String get addToPantry => 'Adicionar à despensa';

  @override
  String get quantity => 'Quantidade';

  @override
  String get unit => 'Unidade';

  @override
  String get expiryDate => 'Data de validade';

  @override
  String get location => 'Local';

  @override
  String get notes => 'Observações';

  @override
  String get save => 'Salvar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Excluir';

  @override
  String get undo => 'Desfazer';

  @override
  String get itemDeleted => 'Item excluído';

  @override
  String get itemAdded => 'Item adicionado à despensa';

  @override
  String get productNotFound => 'Produto não encontrado';

  @override
  String get offline => 'Você está offline — exibindo dados em cache';

  @override
  String get addProductManually => 'Adicionar produto manualmente';

  @override
  String get productName => 'Nome do produto';

  @override
  String get brand => 'Marca';

  @override
  String get barcode => 'Código de barras';

  @override
  String get nameRequired => 'O nome é obrigatório';

  @override
  String get barcodeRequired => 'O código de barras é obrigatório';

  @override
  String get shoppingList => 'Lista de compras';

  @override
  String get addItem => 'Adicionar item';

  @override
  String get clearPurchased => 'Limpar comprados';

  @override
  String get movePurchasedToPantry => 'Mover comprados para a despensa';

  @override
  String get purchased => 'Comprados';

  @override
  String get unpurchased => 'A comprar';

  @override
  String get emptyShoppingList => 'Nada para comprar';

  @override
  String get settings => 'Ajustes';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get language => 'Idioma';

  @override
  String get notifications => 'Notificações de validade';

  @override
  String get notificationsSubtitle => 'Lembre-me antes dos itens vencerem';

  @override
  String get pantries => 'Despensas';

  @override
  String get managePantries => 'Gerenciar despensas';

  @override
  String get createPantry => 'Criar despensa';

  @override
  String get renamePantry => 'Renomear despensa';

  @override
  String get deletePantry => 'Excluir despensa';

  @override
  String get pantryName => 'Nome da despensa';

  @override
  String get deletePantryConfirm =>
      'Excluir esta despensa e todos os seus itens?';

  @override
  String get confirm => 'Confirmar';

  @override
  String get expiryReminderOneDayBefore => 'Vence amanhã';

  @override
  String expiryReminderOneDayBeforeBody(Object product) {
    return '$product vence amanhã.';
  }

  @override
  String get expiryReminderToday => 'Vence hoje';

  @override
  String expiryReminderTodayBody(Object product) {
    return '$product vence hoje.';
  }

  @override
  String get scanAgain => 'Ler novamente';

  @override
  String get recentScans => 'Leituras recentes';

  @override
  String get noRecentScans => 'Nenhuma leitura ainda';

  @override
  String get nutritionPer100 => 'Nutrição por 100 g / 100 ml';

  @override
  String get energy => 'Energia';

  @override
  String get protein => 'Proteínas';

  @override
  String get carbs => 'Carboidratos';

  @override
  String get fat => 'Gorduras';

  @override
  String get fiber => 'Fibras';

  @override
  String get salt => 'Sal';

  @override
  String get ingredients => 'Ingredientes';

  @override
  String get servingSize => 'Porção';

  @override
  String get category => 'Categoria';

  @override
  String get quantityLabel => 'Quantidade da embalagem';

  @override
  String get pieces => 'unidades';

  @override
  String get grams => 'g';

  @override
  String get kilograms => 'kg';

  @override
  String get milliliters => 'ml';

  @override
  String get liters => 'L';

  @override
  String get pantry => 'Despensa';

  @override
  String get fridge => 'Geladeira';

  @override
  String get freezer => 'Freezer';

  @override
  String get selectDate => 'Selecionar data';

  @override
  String get noExpiryDate => 'Sem data de validade';

  @override
  String get addedToShoppingList => 'Adicionado à lista de compras';

  @override
  String get alreadyInPantry => 'Já está nesta despensa';

  @override
  String get dataTab => 'Dados';

  @override
  String get metricsTitle => 'Dados de gastos';

  @override
  String get monthlySpending => 'Gasto mensal';

  @override
  String get spendingPerStore => 'Gasto por loja';

  @override
  String get totalSpent => 'Total gasto';

  @override
  String get noPriceData => 'Ainda não há dados de preço';

  @override
  String get noPriceDataHint =>
      'Registre preços em um produto para ver gráficos aqui.';

  @override
  String get priceHistory => 'Histórico de preços';

  @override
  String get addPrice => 'Adicionar preço';

  @override
  String get store => 'Loja';

  @override
  String get price => 'Preço';

  @override
  String get purchaseDate => 'Data da compra';

  @override
  String get packageQuantity => 'Quantidade da embalagem';

  @override
  String get pricePerUnit => 'Preço por unidade';

  @override
  String get cheapestStore => 'Loja mais barata';

  @override
  String get priceRecorded => 'Preço registrado';

  @override
  String get priceChartTitle => 'Preço ao longo do tempo por loja';

  @override
  String get noHistoryForProduct =>
      'Ainda não há histórico de preços deste produto.';

  @override
  String get enterStore => 'Digite o nome da loja';

  @override
  String get enterPrice => 'Digite o preço';

  @override
  String get whatsNewTitle => 'Novidades';

  @override
  String get whatsNewDismiss => 'Entendi';

  @override
  String get sendFeedback => 'Enviar feedback';

  @override
  String get feedbackType => 'Tipo';

  @override
  String get feedbackTypeBug => 'Bug';

  @override
  String get feedbackTypeFeature => 'Pedido de recurso';

  @override
  String get feedbackTypeOther => 'Outro';

  @override
  String get feedbackTitleLabel => 'Título';

  @override
  String get feedbackDescriptionLabel => 'Descrição';

  @override
  String get feedbackTitleTooShort =>
      'O título precisa de pelo menos 5 caracteres';

  @override
  String get feedbackDescriptionTooShort =>
      'A descrição precisa de pelo menos 10 caracteres';

  @override
  String get feedbackIncludeDiagnostics => 'Incluir diagnósticos';

  @override
  String get feedbackIncludeDiagnosticsSubtitle =>
      'Versão do app, versão do Android, modelo do dispositivo e logs recentes. Você pode revisar e remover antes de enviar.';

  @override
  String get feedbackPrivacyNote =>
      'Os relatos são enviados como issues públicas no GitHub. Revise o conteúdo pré-preenchido e remova qualquer dado pessoal antes de enviar.';

  @override
  String get feedbackSend => 'Enviar';

  @override
  String get feedbackSending => 'Enviando...';

  @override
  String get feedbackDelivered =>
      'Abrindo o GitHub para você revisar e enviar...';

  @override
  String get feedbackQueuedOffline =>
      'Sem internet: salvo e será enviado automaticamente';

  @override
  String get feedbackQueuedFailed =>
      'Não foi possível abrir agora: salvo e vai tentar de novo automaticamente';

  @override
  String get feedbackError => 'Algo deu errado ao enviar o feedback';

  @override
  String pendingFeedback(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count relatos pendentes',
      one: '1 relato pendente',
    );
    return '$_temp0';
  }

  @override
  String get retryNow => 'Tentar agora';

  @override
  String get privacyPolicy => 'Política de privacidade';

  @override
  String get scanModeBarcode => 'Código de barras';

  @override
  String get scanModeReceipt => 'Cupom fiscal';

  @override
  String get scanReceiptHint =>
      'Aponte a câmera para o QR Code do cupom fiscal';

  @override
  String get notAReceiptQr => 'Esse QR Code não é de cupom fiscal';

  @override
  String get fetchingReceipt => 'Baixando a nota fiscal...';

  @override
  String get receiptQueuedOffline =>
      'Sem internet: o cupom foi salvo e será processado depois';

  @override
  String get receiptFetchPending => 'Este cupom ainda não foi baixado';

  @override
  String get receiptReviewTitle => 'Revisar cupom';

  @override
  String get identifyProduct => 'Identificar produto';

  @override
  String get unknownProductQuestion => 'Que produto é este?';

  @override
  String get aliasSaved =>
      'Produto identificado — próximos cupons desta loja não perguntam de novo';

  @override
  String addItemsToPantry(int count) {
    return 'Adicionar $count itens à despensa';
  }

  @override
  String itemsAdded(int count) {
    return '$count itens adicionados à despensa';
  }

  @override
  String get receiptError => 'Não foi possível processar este cupom';

  @override
  String get clearFiscalData => 'Limpar dados fiscais';

  @override
  String get clearFiscalDataConfirm =>
      'Apagar todos os cupons, itens e apelidos de produtos guardados neste dispositivo?';

  @override
  String get fiscalDataCleared => 'Dados fiscais apagados';

  @override
  String get proTitle => 'Pantry Pro';

  @override
  String get proIntro => 'Desbloqueie a experiência completa do Pantry App:';

  @override
  String get proFeatureUnlimitedPantries => 'Despensas ilimitadas';

  @override
  String get proFeatureMetrics => 'Métricas avançadas de preços e dados';

  @override
  String get proFeatureSupport => 'Apoie o desenvolvimento independente';

  @override
  String get proActiveTitle => 'Pantry Pro está ativo';

  @override
  String get proActiveSubtitle => 'Obrigado por apoiar o app';

  @override
  String get proProductsUnavailable =>
      'Os produtos Pro não estão disponíveis agora';

  @override
  String get proPurchaseFailed => 'Não foi possível iniciar a compra';

  @override
  String get proRestore => 'Restaurar compras';

  @override
  String get proRestoreDone => 'Compras restauradas';

  @override
  String get proRestoreUnavailable => 'Loja indisponível para restaurar';

  @override
  String get settingsPro => 'Pantry Pro';

  @override
  String get settingsRestorePurchases => 'Restaurar compras';

  @override
  String get pantryLimitReached => 'Limite de despensas atingido';

  @override
  String pantryLimitReachedBody(int count) {
    return 'A versão gratuita inclui até $count despensas. Desbloqueie despensas ilimitadas com o Pantry Pro.';
  }

  @override
  String get viewPro => 'Ver Pantry Pro';

  @override
  String get adsPreferences => 'Preferências de anúncios';

  @override
  String get exportBackup => 'Exportar backup';

  @override
  String get importBackup => 'Importar backup';

  @override
  String get backupExported => 'Backup exportado';

  @override
  String get backupImported =>
      'Backup importado — reinicie o app para ver os dados restaurados';

  @override
  String get backupFailed => 'Falha ao importar o backup';

  @override
  String get proFeatureBackup => 'Backup local (exportar/importar)';
}
