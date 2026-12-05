/// Все надписи в одном месте: так проще добавить казахский язык.
/// Совпадает с версией в pubspec.yaml: это проверяет тест.
const appVersion = '1.9.0';

class S {
  static const products = 'Товары';
  static const sale = 'Продажа';
  static const scan = 'Сканер';
  static const debts = 'Долги';
  static const report = 'Отчёт';
  static const back = 'Назад';
  static const cancel = 'Отмена';

  static const search = 'Название или штрихкод';
  static const nothingFound = 'Ничего не найдено';
  static const newProduct = 'Новый товар';
  static const editProduct = 'Изменить товар';
  static const name = 'Название';
  static const barcode = 'Штрихкод';
  static const price = 'Цена, ₸';
  static const stock = 'Остаток, шт';
  static const received = 'Приход, шт';
  static const save = 'Сохранить';
  static const fillAll = 'Заполните все поля';
  static const badPrice = 'Укажите цену больше нуля';
  static const barcodeTaken = 'Такой штрихкод уже есть';
  static const toCart = 'В корзину';
  static const noStock = 'Больше нет на складе';
  static const outOfStock = 'Нет в наличии';
  static String inStock(int qty) => 'На складе: $qty шт';
  static String pieces(int qty) => '$qty шт';

  static const emptyCart = 'Корзина пуста';
  static const emptyCartHint = 'Добавьте товар из списка или отсканируйте';
  static const total = 'К оплате';
  static const cash = 'Наличные';
  static const onDebt = 'В долг';
  static const transfer = 'Kaspi';
  static const paidTransfer = 'Перевод Kaspi';
  static const checkTransfer = 'Проверьте, что перевод пришёл';
  static const average = 'Средний чек';
  static const addMore = 'Добавить ещё';
  static const sendReceipt = 'Отправить чек';
  static const removeOne = 'Убрать одну';
  static const addOne = 'Добавить одну';
  static const slideToPay = 'Проведите для оплаты';
  static const slideToDebt = 'Проведите: в долг';
  static const chooseCustomer = 'Выбрать клиента';
  static const newCustomer = 'Новый клиент';
  static const customerName = 'Имя клиента';
  static const needName = 'Напишите имя клиента';
  static const phone = 'Телефон';
  static const receivedMoney = 'Получено от покупателя';
  static const discount = 'Скидка';
  static const applyDiscount = 'Применить';
  static const removeDiscount = 'Убрать скидку';
  static const tooBigDiscount = 'Скидка должна быть меньше суммы чека';
  static String minus(String sum) => '−$sum';
  static String toPay(String sum) => 'К оплате: $sum';
  static String withDiscount(String how, String sum) => '$how · скидка $sum';
  static const countChange = 'Посчитать сдачу';
  static const change = 'Сдача';
  static const notEnough = 'Не хватает';
  static const erase = 'Стереть';
  static const saleDone = 'Продажа проведена';
  static const debtDone = 'Долг записан';
  static String shortStock(String name) => 'Не хватает на складе: $name';
  static const badAmount = 'Сумма должна быть от 1 до остатка долга';

  static const allDebts = 'Нам должны';
  static const noDebts = 'Долгов нет';
  static String overdue(int days) => 'Просрочен: $days дн.';
  static String debtSince(String date) => 'Долг с $date';
  static String debtLine(String sum) => 'Долг: $sum';
  static const takePayment = 'Принять';
  static String takeSum(String sum) => 'Принять $sum';
  static String overdueTotal(String sum) => 'Из них просрочено: $sum';
  static const enterReceived = 'Выберите сумму или наберите её';
  static const resetSearch = 'Сбросить поиск';
  static const addThisCode = 'Добавить товар с этим кодом';
  static const about = 'О приложении';
  static const version = 'Smart Store, версия $appVersion';
  static const aboutText =
      'Учёт для небольшого магазина: товары, продажи, долги и отчёт.';
  static const privacyTitle = 'Ваши данные';
  static const privacyText =
      'Всё хранится только на этом телефоне и никуда не отправляется. '
      'Камера нужна, чтобы читать штрихкоды, снимки не сохраняются. '
      'Звонок и WhatsApp открываются только по вашему нажатию.';
  static const demoData = 'Вернуть демо-данные';
  static const startFailed = 'Не получилось открыть базу данных';
  static const retry = 'Попробовать ещё раз';
  static const allSum = 'Вся сумма';
  static const paymentDone = 'Оплата принята';
  static const tenge = 'тенге';
  static const removedFromCart = 'Убрали из корзины';
  static const swipeHint = 'Смахните строку влево, чтобы убрать';

  static const revenue = 'Выручка сегодня';
  static String ofPlan(int percent, String plan) => '$percent% от плана $plan';
  static const debtPaid = 'Вернули долгов';
  static const topToday = 'Лучше всего продаётся';
  static const noSales = 'Сегодня продаж ещё нет';
  static const lowStock = 'Заканчивается';
  static const resetTitle = 'Вернуть демо-данные?';
  static const resetText =
      'Все товары, продажи и долги заменятся на учебный набор.';
  static const reset = 'Вернуть';
  static const resetDone = 'Демо-данные восстановлены';

  static String andMore(int count) => 'и ещё позиций: $count';
  static const deleteProduct = 'Удалить товар';
  static const deleteTitle = 'Удалить товар?';
  static String deleteText(String name) =>
      '«$name» пропадёт из списка. Старые чеки останутся.';
  static const delete = 'Удалить';
  static const productDeleted = 'Товар удалён';
  static const clear = 'Очистить';
  static const qtyTitle = 'Сколько штук';
  static const done = 'Готово';
  static const qtyLabel = 'шт';
  static const editCustomer = 'Изменить';
  static const customerData = 'Данные клиента';
  static const history = 'История';
  static const payment = 'Оплата';
  static const week = 'Выручка по дням';
  static const days7 = '7 дней';
  static const days30 = '30 дней';
  static String periodTotal(String sum) => 'Всего $sum';
  static const weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
  static const scanCode = 'Сканировать штрихкод';

  static const popular = 'Ходовые товары';
  static const scanButton = 'Сканировать';
  static const exactCash = 'Без сдачи';
  static const receiptsToday = 'Чеки за сегодня';
  static const cancelSale = 'Отменить продажу';
  static const cancelSaleTitle = 'Отменить продажу?';
  static String cancelSaleText(String sum) =>
      'Чек на $sum удалится, товар вернётся на склад.';
  static const keep = 'Оставить';
  static const saleCancelled = 'Продажа отменена, товар вернулся на склад';
  static const saleGone = 'Этот чек уже отменён';
  static const saleHasPayments =
      'Нельзя отменить: по этому долгу уже есть оплата';
  static String boughtOnDebt(String name) => 'В долг: $name';
  static const paidCash = 'Наличные';

  static const filterAll = 'Все';
  static const filterLow = 'Заканчивается';
  static const filterOut = 'Нет в наличии';

  static const call = 'Позвонить';
  static const whatsapp = 'WhatsApp';
  static const cannotOpen = 'Не получилось открыть приложение';
  static String reminder(String sum) =>
      'Здравствуйте! Напоминаем: ваш долг в нашем магазине: $sum. Спасибо!';

  static const manualCode = 'Или введите штрихкод';
  static const find = 'Найти';
  static const aim = 'Наведите камеру на штрихкод';
  static const torch = 'Фонарик';
  static const notFound = 'Товара с таким кодом нет';
  static const addIt = 'Добавить товар';
  static const noCamera = 'Камера недоступна. Введите код вручную.';
  static const undo = 'Отменить';
  static const oneMore = 'Ещё один';
  static String inCart(int qty) => 'В корзине: $qty шт';
  static String goToSale(String sum) => 'К продаже: $sum';
}
