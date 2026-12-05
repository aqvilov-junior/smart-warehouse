#Область ОбработчикиСобытийФормы

&НаСервере
Процедура ПриСозданииНаСервере(Отказ, СтандартнаяОбработка)

	Сообщение = "Введите название, код или штрихкод товара и нажмите «Найти».";
	Элементы.КнопкаУмноеРаспределение.Видимость = Ложь;
	ЗагрузитьКартуНаСервере();

КонецПроцедуры

&НаКлиенте
Процедура ПриОткрытии(Отказ)
	ПодключитьОбработчикОжидания("ОбновитьКартуПоТаймеру", 10, Ложь);
КонецПроцедуры

&НаКлиенте
Процедура ПриЗакрытии(ЗавершениеРаботы)
	ОтключитьОбработчикОжидания("ОбновитьКартуПоТаймеру");
КонецПроцедуры

#КонецОбласти

#Область ОбработчикиСобытийЭлементовШапкиФормы

&НаКлиенте
Процедура КартаСкладаПриНажатии(Элемент, ДанныеСобытия, СтандартнаяОбработка)

	Адрес = Элементы.КартаСклада.Документ.window.getSelectedCellAddress();
	Если Не ПустаяСтрока(Адрес) Тогда
		ПоказатьСодержимоеЯчейкиНаСервере(Адрес);
	КонецЕсли;

КонецПроцедуры

&НаКлиенте
Процедура ЯчейкаИсточникНачалоВыбора(Элемент, ДанныеВыбора, ВыборДобавлением, СтандартнаяОбработка)

	ОбновитьСписокЯчеек();

КонецПроцедуры

&НаКлиенте
Процедура ТипОперацииПриИзменении(Элемент)

	ОбновитьВидимостьПолейЗадания();
	ОбновитьВидимостьУмногоРаспределения();

КонецПроцедуры

#КонецОбласти

#Область ОбработчикиСобытийЭлементовТаблицыФормыНайденныеТовары

&НаКлиенте
Процедура ВыборТовара(Элемент)

	ТекущаяСтрока = Элементы.НайденныеТовары.ТекущиеДанные;
	Если ТекущаяСтрока = Неопределено Тогда
		Возврат;
	КонецЕсли;

	ЗаполнитьОстаткиНаСервере(ТекущаяСтрока.Товар);

КонецПроцедуры

#КонецОбласти

#Область ОбработчикиКомандФормы

&НаКлиенте
Процедура НайтиТовары(Команда)

	НайтиТоварыНаСервере(СтрокаПоиска);

КонецПроцедуры

&НаКлиенте
Процедура СоздатьЗадание(Команда)

	ТекущаяСтрока = Элементы.НайденныеТовары.ТекущиеДанные;
	Если ТекущаяСтрока = Неопределено И ПозицииЗадания.Количество() = 0 Тогда
		Сообщение = "Сначала найдите товар и выберите строку в списке.";
		Возврат;
	КонецЕсли;

	Товар = ?(ТекущаяСтрока = Неопределено, Неопределено, ТекущаяСтрока.Товар);
	Результат = СоздатьЗаданиеНаСервере(Товар);
	Сообщение = Результат.Сообщение;
	Если Не Результат.Успешно Тогда
		ПоказатьПредупреждение(, Результат.Сообщение);
	КонецЕсли;
	ЗагрузитьКартуНаСервере();
	ОбновитьВидимостьУмногоРаспределения();

КонецПроцедуры

&НаКлиенте
Процедура ОбновитьКартуПоТаймеру()
	ЗагрузитьКартуНаСервере();
КонецПроцедуры

&НаКлиенте
Процедура ОбновитьКарту(Команда)
	ЗагрузитьКартуНаСервере();
КонецПроцедуры

&НаКлиенте
Процедура ПровестиПеремещение(Команда)

	Если Не ЗначениеЗаполнено(ТоварКарты) Тогда
		Сообщение = "Найдите и выберите товар.";
		Возврат;
	КонецЕсли;
	Если Не ЗначениеЗаполнено(ЯчейкаИсточник) Или Не ЗначениеЗаполнено(ЯчейкаНазначение)
		Или ЯчейкаИсточник = ЯчейкаНазначение Или КоличествоПлан <= 0 Тогда
		Сообщение = "Укажите разные ячейки «Откуда» и «Куда» и количество больше нуля.";
		Возврат;
	КонецЕсли;

	ПровестиПеремещениеНаСервере();

КонецПроцедуры

&НаКлиенте
Процедура УмноеРаспределение(Команда)

	Если ПозицииЗадания.Количество() = 0 Тогда
		Сообщение = "Умное распределение заполняет ячейки в составе задания. Сначала нажмите «Добавить товар в состав».";
		Возврат;
	КонецЕсли;

	Результат = УмноеРаспределениеНаСервере();
	Сообщение = Результат.Сообщение;
	Если Не Результат.Успешно Тогда
		ПоказатьПредупреждение(, Результат.Сообщение);
	КонецЕсли;

КонецПроцедуры

#КонецОбласти

#Область ОбработчикиОповещений

#КонецОбласти

#Область СлужебныеПроцедурыИФункции
&НаСервере
Процедура ЗагрузитьКартуНаСервере()
	Попытка
		НовоеПредставление = ПредставлениеКарты(СкладскиеОперации.ДанныеКартыСклада());
		Если КартаHTML <> НовоеПредставление Тогда
			КартаHTML = НовоеПредставление;
		КонецЕсли;
	Исключение
		КартаHTML = "<p>Не удалось загрузить карту склада. Повторите попытку кнопкой «Обновить карту».</p>";
		Сообщение = "Ошибка загрузки карты: " + ОписаниеОшибки();
	КонецПопытки;
КонецПроцедуры

&НаСервере
Функция ПредставлениеКарты(Карта)

	Карточки = Новый Массив;
	Сетка = Новый Массив;
	Номер = 0;

	Для Каждого Зона Из СтрРазделить("A,B", ",") Цикл
		КоличествоЯчеек = 0;
		ПустыеЯчейки = 0;
		Итого = 0;
		Адреса = Новый Массив;
		Для Каждого Ячейка Из Карта.cells Цикл
			Если Ячейка.zone <> Зона Тогда
				Продолжить;
			КонецЕсли;

			Номер = Номер + 1;
			Ключ = Формат(Номер, "ЧГ=0");
			КоличествоЯчеек = КоличествоЯчеек + 1;
			Итого = Итого + Ячейка.quantity;
			Если Ячейка.quantity = 0 Тогда
				ПустыеЯчейки = ПустыеЯчейки + 1;
			КонецЕсли;

			ОстатокТовара = ОстатокВыбранногоТовара(Ячейка);
			Класс = ЦветКарточки(Ячейка.quantity) + ?(ОстатокТовара > 0, " match", "")
				+ ?(Ячейка.quantity > 0, "", " empty") + ?(Номер = 1, " selected", "");
			Адреса.Добавить("<button type='button' class='cell " + Класс + "' data-cell-key='" + Ключ
				+ "' data-address='" + ЭкранироватьHTML(Ячейка.address)
				+ "' aria-pressed='" + ?(Номер = 1, "true", "false") + "'>"
				+ "<b>" + ЭкранироватьHTML(Ячейка.address) + "</b>"
				+ "<span class='bin'>" + КоличествоДляКарты(Ячейка.quantity) + " шт.</span>"
				+ ?(ОстатокТовара > 0, "<small>Товар: " + КоличествоДляКарты(ОстатокТовара) + " шт.</small>", "")
				+ "</button>");
			Карточки.Добавить("<div data-card-key='" + Ключ + "'" + ?(Номер = 1, "", " hidden") + ">"
				+ КарточкаЯчейки(Ячейка) + "</div>");
		КонецЦикла;

		Сетка.Добавить("<section data-zone='" + Зона + "'" + ?(Зона = "B", " hidden", "") + ">" + УправлениеЗоной3D(Зона)
			+ "<p class='meta'>Ячеек: "
			+ КоличествоДляКарты(КоличествоЯчеек) + " · Остаток: " + КоличествоДляКарты(Итого)
			+ " шт. · Нулевой остаток: " + КоличествоДляКарты(ПустыеЯчейки) + "</p>");
		Если КоличествоЯчеек = 0 Тогда
			Сетка.Добавить("<p>В справочнике нет ячеек этой зоны.</p>");
		Иначе
			Сетка.Добавить("<div class='grid'>" + СтрСоединить(Адреса, "") + "</div>");
		КонецЕсли;
		Сетка.Добавить("</section>");
	КонецЦикла;

	Возврат "<!doctype html><html lang='ru' class='stock-map'><head><meta charset='utf-8'>"
		+ "<meta name='viewport' content='width=device-width, initial-scale=1'><style>"
		+ "*{box-sizing:border-box}body{margin:0;padding:10px;background:#eff3ef;color:#183b36;font:14px/1.4 Arial,sans-serif}"
		+ ".layout{display:grid;grid-template-columns:minmax(0,3fr) minmax(160px,1fr);gap:10px;align-items:start}"
		+ "main,aside{min-width:0}section,aside{padding:10px;border-radius:10px}"
		+ "section{background:white;margin-bottom:8px}h2,h3,p{margin:0 0 6px}.meta{color:#405e56}"
		+ ".grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(84px,1fr));gap:5px}"
		+ ".cell{display:block;margin:4px;border:1px solid #b7cfc4;border-radius:6px;padding:5px 8px;cursor:pointer;overflow-wrap:anywhere}"
		+ ".cell b,.cell small{display:block}.cell.match{border:2px solid #126457}.cell small{font-weight:bold}.low{background:#dcefdc}.medium{background:#fff2bf}.high{background:#ffdfc5}.full{background:#f7cece}"
		+ "aside{background:#183e39;color:white;overflow-wrap:anywhere;max-height:420px;overflow:auto}"
		+ "aside small{color:#b8eaca}.items{margin:6px 0 0;padding-left:17px}.items li{margin-bottom:5px}"
		+ "@media(max-width:620px){.layout{grid-template-columns:1fr}}"
		+ ".rack-stage{position:relative;height:390px;overflow:hidden;border-radius:12px;background:radial-gradient(ellipse at 50% 77%,#b5bbc2,#e3e5e7 65%,#f1f2f3)}"
		+ "@media(max-width:900px){.rack-stage{height:340px}}@media(max-width:620px){.rack-stage{height:290px}}"
		+ ".rack-stage canvas{position:absolute;top:0;left:0;width:100%;height:100%}"
		+ ".rack-stage canvas:first-child{touch-action:pan-y;cursor:grab}"
		+ ".rack-stage canvas:first-child:active{cursor:grabbing}"
		+ ".rack-stage canvas:last-child{pointer-events:none}"
		+ ".grid.scene-source{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%);white-space:nowrap;pointer-events:none}"
		+ ".grid.scene-source:focus-within{position:static;width:auto;height:auto;overflow:visible;clip-path:none;white-space:normal;pointer-events:auto}"
		+ ".zone-heading{display:flex;justify-content:space-between;align-items:flex-start;gap:12px;margin-bottom:8px}"
		+ ".zone-heading h2{margin-bottom:0}"
		+ ".zone-actions{display:flex;gap:5px;align-items:center}"
		+ ".zone-actions button,.zone-settings summary,.color-panel button{display:grid;place-items:center;min-width:34px;min-height:34px;border:1px solid #bcc2c9;background:#fff;color:#233249;border-radius:8px;font:inherit;cursor:pointer}"
		+ ".zone-actions button:hover,.zone-settings summary:hover,.color-panel button:hover{background:#e7eaee}"
		+ ".zone-settings{position:relative;z-index:5}"
		+ ".zone-settings summary{font-size:21px;line-height:1;list-style:none}"
		+ ".zone-settings summary::-webkit-details-marker{display:none}"
		+ ".color-panel{position:absolute;top:calc(100% + 6px);right:0;width:220px;background:#fcfcfc;padding:12px;border:1px solid #d5d9de;border-radius:10px;box-shadow:0 6px 20px #19263429}"
		+ ".color-panel label{display:flex;justify-content:space-between;align-items:center;gap:8px;margin-bottom:8px}"
		+ ".color-panel fieldset{margin:0 0 8px;padding:4px 0;border:0;min-width:0}.color-panel legend{padding:0;font-weight:bold}"
		+ ".color-panel .palette-options{display:grid;grid-template-columns:repeat(7,minmax(0,1fr));gap:4px}.color-panel .swatch{display:block;width:100%;height:21px;min-width:0;min-height:0;border-radius:4px;vertical-align:middle}.color-panel .swatch[aria-pressed=true]{outline:2px solid #253247;outline-offset:1px}"
		+ ".color-panel button{width:100%;font-size:13px}"
		+ "body{background:linear-gradient(145deg,#f3f4f5,#dadde0 62%,#ccd0d4) fixed;color:#1b2d47}section{background:linear-gradient(145deg,#fcfcfc,#eeeff0)}"
		+ "button.cell{font:inherit;text-align:left}.stock-details [hidden]{display:none}"
		+ "aside{align-self:start;position:sticky;top:10px}"
		+ "html.stock-map,html.stock-map body{overflow:hidden}html.stock-map body{padding:8px}"
		+ ".stock-map .layout{grid-template-columns:minmax(0,3fr) minmax(135px,1fr);gap:8px}"
		+ ".stock-map section{margin-bottom:0;padding:7px}.stock-map section[hidden]{display:none}"
		+ ".stock-map .meta{margin-bottom:3px}.stock-map .zone-heading{margin-bottom:4px;align-items:center;flex-wrap:wrap}"
		+ ".stock-map .rack-stage{height:calc(100vh - 130px);min-height:84px;max-height:405px}"
		+ ".stock-map aside{top:auto;max-height:none;overflow:visible}.stock-card-window{max-height:calc(100vh - 76px);overflow:hidden}"
		+ ".zone-tabs{display:flex;gap:6px;margin-bottom:5px}.zone-tabs button,.card-scroll button{padding:3px 8px;border:1px solid #b7c1cc;border-radius:6px;background:#fff;color:#1b2d47;font:inherit;cursor:pointer}"
		+ ".zone-tabs [aria-pressed=true]{background:#1b3d64;color:white;border-color:#1b3d64}.card-scroll{display:flex;gap:6px;margin-top:4px}.card-scroll[hidden]{display:none}"
		+ "</style></head><body><div class='layout'><main>"
		+ "<div class='zone-tabs' aria-label='Зона склада'>"
		+ "<button type='button' data-zone-tab='A' aria-pressed='true'>Зона A</button>"
		+ "<button type='button' data-zone-tab='B' aria-pressed='false'>Зона B</button></div>"
		+ "<div class='racks'>" + СтрСоединить(Сетка, "") + "</div></main>"
		+ "<aside><small>Выбранная ячейка</small>"
		+ ?(Номер = 0, "<p>Нет ячеек для выбора.</p>",
			"<div class='stock-card-window'><div class='stock-details' aria-live='polite'>"
			+ СтрСоединить(Карточки, "") + "</div></div>"
			+ "<div class='card-scroll' hidden><button type='button' data-card-scroll='-1'>Назад</button>"
			+ "<button type='button' data-card-scroll='1'>Далее</button></div>")
		+ "</aside></div><script>" + СценарийКарты3D() + "</script></body></html>";

КонецФункции

&НаСервере
Функция КарточкаЯчейки(Ячейка)

	HTML = "<h3>" + ЭкранироватьHTML(Ячейка.address)
		+ "</h3><p>Всего: " + КоличествоДляКарты(Ячейка.quantity) + " шт.</p>"
		+ ?(Ячейка.capacity > 0, "<p>Вместимость: " + КоличествоДляКарты(Ячейка.capacity) + " шт.</p>",
			"<p>Вместимость не указана.</p>");
	Если Ячейка.items.Количество() = 0 Тогда
		Возврат HTML + "<p>Товаров с остатком нет.</p>";
	КонецЕсли;

	HTML = HTML + "<ul class='items'>";
	Для Каждого Товар Из Ячейка.items Цикл
		HTML = HTML + "<li><small>" + ЭкранироватьHTML(Товар.sku) + "</small><br>"
			+ ЭкранироватьHTML(Товар.name) + " — " + КоличествоДляКарты(Товар.quantity) + " шт.</li>";
	КонецЦикла;
	Возврат HTML + "</ul>";

КонецФункции

&НаСервере
Функция ЦветКарточки(Количество)

	Если Количество >= 30 Тогда
		Возврат "full";
	ИначеЕсли Количество >= 20 Тогда
		Возврат "high";
	ИначеЕсли Количество >= 10 Тогда
		Возврат "medium";
	КонецЕсли;
	Возврат "low";

КонецФункции

&НаСервере
Функция КоличествоДляКарты(Количество)
	Возврат Формат(Количество, "ЧГ=0; ЧН=0");
КонецФункции

&НаСервере
Функция ЭкранироватьHTML(Знач Текст)
	Результат = Строка(Текст);
	Результат = СтрЗаменить(Результат, "&", "&amp;");
	Результат = СтрЗаменить(Результат, "<", "&lt;");
	Результат = СтрЗаменить(Результат, ">", "&gt;");
	Результат = СтрЗаменить(Результат, """", "&quot;");
	Результат = СтрЗаменить(Результат, "'", "&#39;");
	Возврат Результат;
КонецФункции

&НаСервере
Процедура НайтиТоварыНаСервере(Знач СтрокаПоиска)

	НайденныеТовары.Очистить();
	Остатки.Очистить();
	ТоварКарты = Справочники.Товары.ПустаяСсылка();
	Если ПустаяСтрока(СокрЛП(СтрокаПоиска)) Тогда
		Сообщение = "Введите название, код или штрихкод товара.";
		ЗагрузитьКартуНаСервере();
		Возврат;
	КонецЕсли;

	Данные = СкладскиеОперации.ПоискТоваровПоНаименованию(СтрокаПоиска);

	Для Каждого СтрокаДанных Из Данные Цикл
		НоваяСтрока = НайденныеТовары.Добавить();
		НоваяСтрока.Товар = СтрокаДанных.Товар;
		НоваяСтрока.ТоварКод = СтрокаДанных.Код;
		НоваяСтрока.ТоварНаименование = СтрокаДанных.Наименование;
		НоваяСтрока.ТоварШтрихкод = СтрокаДанных.Штрихкод;
		НоваяСтрока.ТоварОстаток = СтрокаДанных.Остаток;
	КонецЦикла;

	Если НайденныеТовары.Количество() = 1 Тогда
		ЗаполнитьОстаткиНаСервере(НайденныеТовары[0].Товар);
	Иначе
		Сообщение = СтрШаблон("Найдено позиций: %1. Выберите товар, чтобы подсветить его ячейки.",
			НайденныеТовары.Количество());
		ЗагрузитьКартуНаСервере();
	КонецЕсли;

КонецПроцедуры

&НаСервере
Процедура ЗаполнитьОстаткиНаСервере(Знач Товар)

	ТоварКарты = Товар;
	Остатки.Очистить();

	Данные = СкладскиеОперации.ОстаткиТовараПоЯчейкам(Товар);

	Для Каждого СтрокаДанных Из Данные Цикл
		НоваяСтрока = Остатки.Добавить();
		НоваяСтрока.ОстатокАдрес = СтрокаДанных.Адрес;
		НоваяСтрока.ОстатокКоличество = СтрокаДанных.Количество;
	КонецЦикла;

	Сообщение = СтрШаблон("Адресов с остатком: %1.", Остатки.Количество());
	ЗагрузитьКартуНаСервере();
	ОбновитьВидимостьУмногоРаспределения();

КонецПроцедуры

&НаСервере
Процедура ЯчейкаИсточникПараметрыВыбора(ПараметрыВыбора, СтандартнаяОбработка)

	Если (ТипОперации <> Перечисления.ТипыОпераций.Перемещение
		И ТипОперации <> Перечисления.ТипыОпераций.Отбор)
		Или Не ЗначениеЗаполнено(ТоварКарты) Тогда
		Возврат;
	КонецЕсли;

	Данные = СкладскиеОперации.ОстаткиТовараПоЯчейкам(ТоварКарты);
	Ячейки = Новый Массив;
	Для Каждого Строка Из Данные Цикл
		Ячейки.Добавить(Строка.Ячейка);
	КонецЦикла;

	Если Ячейки.Количество() = 0 Тогда
		Ячейки.Добавить(Справочники.Ячейки.ПустаяСсылка());
	КонецЕсли;

	ПараметрыВыбора.Отбор = Новый ФиксированнаяСтруктура("Ссылка", Новый ФиксированныйМассив(Ячейки));

КонецПроцедуры

&НаСервере
Процедура ОбновитьСписокЯчеек()

	Если (ТипОперации = Перечисления.ТипыОпераций.Перемещение
		Или ТипОперации = Перечисления.ТипыОпераций.Отбор)
		И ЗначениеЗаполнено(ТоварКарты) Тогда
		Данные = СкладскиеОперации.ОстаткиТовараПоЯчейкам(ТоварКарты);
	Иначе
		Данные = СкладскиеОперации.ВсеЯчейки();
	КонецЕсли;

	Ячейки = Новый Массив;
	Для Каждого Строка Из Данные Цикл
		Ячейки.Добавить(Строка.Ячейка);
	КонецЦикла;

	Элементы.ЯчейкаИсточник.СписокВыбора.ЗагрузитьЗначения(Ячейки);

КонецПроцедуры

&НаСервере
Процедура ПоказатьСодержимоеЯчейкиНаСервере(Знач Адрес)

	Ячейка = СкладскиеОперации.НайтиЯчейкуПоАдресу(Адрес);
	Если Не ЗначениеЗаполнено(Ячейка) Тогда
		Сообщение = СтрШаблон("Ячейка %1 не найдена.", Адрес);
		Возврат;
	КонецЕсли;

	ВыбранныйАдрес = Адрес;
	НайденныеТовары.Очистить();
	Остатки.Очистить();

	Данные = СкладскиеОперации.ТоварыЯчейки(Ячейка);
	Для Каждого СтрокаДанных Из Данные Цикл
		НоваяСтрока = НайденныеТовары.Добавить();
		НоваяСтрока.Товар = СтрокаДанных.Товар;
		НоваяСтрока.ТоварКод = СтрокаДанных.Код;
		НоваяСтрока.ТоварНаименование = СтрокаДанных.Наименование;
		НоваяСтрока.ТоварШтрихкод = СтрокаДанных.Штрихкод;
		НоваяСтрока.ТоварОстаток = СтрокаДанных.Количество;
	КонецЦикла;

	Если НайденныеТовары.Количество() = 0 Тогда
		Сообщение = СтрШаблон("В ячейке %1 нет товаров с остатком.", Адрес);
	Иначе
		Сообщение = СтрШаблон("В ячейке %1 позиций: %2.", Адрес, НайденныеТовары.Количество());
	КонецЕсли;

КонецПроцедуры

&НаСервере
Функция ОстатокВыбранногоТовара(Ячейка)

	Если ЗначениеЗаполнено(ТоварКарты) Тогда
		Для Каждого Товар Из Ячейка.items Цикл
			Если Товар.product = ТоварКарты Тогда
				Возврат Товар.quantity;
			КонецЕсли;
		КонецЦикла;
	КонецЕсли;
	Возврат 0;

КонецФункции

&НаСервере
Процедура ПровестиПеремещениеНаСервере()

	НачатьТранзакцию();
	Попытка
		Задание = СкладскиеОперации.СоздатьЗадание(Перечисления.ТипыОпераций.Перемещение,
			ТоварКарты, ЯчейкаИсточник, ЯчейкаНазначение, КоличествоПлан, "Перемещение с рабочего места оператора");
		СкладскиеОперации.ВыполнитьЗадание(Задание, КоличествоПлан);
		ЗафиксироватьТранзакцию();
	Исключение
		ОтменитьТранзакцию();
		Сообщение = "Перемещение не проведено. " + ОписаниеОшибки();
		Возврат;
	КонецПопытки;

	КоличествоПлан = 0;
	ЗаполнитьОстаткиНаСервере(ТоварКарты);
	Сообщение = СтрШаблон("Перемещение проведено. %1", Задание);

КонецПроцедуры

&НаСервере
Функция СоздатьЗаданиеНаСервере(Знач Товар)

	Позиции = Новый Массив;
	Для Каждого Позиция Из ПозицииЗадания Цикл
		Позиции.Добавить(Новый Структура("Товар, ЯчейкаИсточник, ЯчейкаНазначение, КоличествоПлан",
			Позиция.Товар, Позиция.ЯчейкаИсточник, Позиция.ЯчейкаНазначение, Позиция.КоличествоПлан));
	КонецЦикла;
	Если Позиции.Количество() = 0 Тогда
		Позиции.Добавить(Новый Структура("Товар, ЯчейкаИсточник, ЯчейкаНазначение, КоличествоПлан",
			Товар, ЯчейкаИсточник, ЯчейкаНазначение, КоличествоПлан));
	КонецЕсли;

	Попытка
		Задание = СкладскиеОперации.СоздатьЗаданиеИзПозиций(ТипОперации, Позиции);
	Исключение
		Возврат Новый Структура("Успешно, Сообщение", Ложь, КраткоеПредставлениеОшибки(ИнформацияОбОшибке()));
	КонецПопытки;
	ПозицииЗадания.Очистить();
	Возврат Новый Структура("Успешно, Сообщение", Истина, СтрШаблон("Задание № %1 доступно кладовщику. Позиций: %2.", Задание.Номер, Позиции.Количество()));

КонецФункции

&НаСервере
Процедура ОбновитьВидимостьПолейЗадания()

	Если ТипОперации = Перечисления.ТипыОпераций.Размещение Тогда
		// При размещении вводится только ячейка назначения и количество.
		Элементы.ЯчейкаИсточник.Видимость = Ложь;
		Элементы.ЯчейкаНазначение.Видимость = Истина;
	ИначеЕсли ТипОперации = Перечисления.ТипыОпераций.Отбор Тогда
		// При отборе вводится только ячейка источника и количество.
		Элементы.ЯчейкаИсточник.Видимость = Истина;
		Элементы.ЯчейкаНазначение.Видимость = Ложь;
	Иначе
		// Для перемещения поля источника и назначения остаются видимыми.
		Элементы.ЯчейкаИсточник.Видимость = Истина;
		Элементы.ЯчейкаНазначение.Видимость = Истина;
	КонецЕсли;

КонецПроцедуры

&НаКлиенте
Процедура ДобавитьПозицию(Команда)

	ТекущаяСтрока = Элементы.НайденныеТовары.ТекущиеДанные;
	Если ТекущаяСтрока = Неопределено Тогда
		Сообщение = "Сначала найдите и выберите товар.";
		Возврат;
	КонецЕсли;
	Если КоличествоПлан <= 0 Тогда
		Сообщение = "Укажите положительное количество товара.";
		Возврат;
	КонецЕсли;

	НоваяПозиция = ПозицииЗадания.Добавить();
	НоваяПозиция.Товар = ТекущаяСтрока.Товар;
	НоваяПозиция.КодТовара = ТекущаяСтрока.ТоварКод;
	НоваяПозиция.ЯчейкаИсточник = ЯчейкаИсточник;
	НоваяПозиция.ЯчейкаНазначение = ЯчейкаНазначение;
	НоваяПозиция.КоличествоПлан = КоличествоПлан;
	Элементы.ПозицииЗадания.ТекущаяСтрока = НоваяПозиция.ПолучитьИдентификатор();
	Сообщение = СтрШаблон("В составе задания %1 поз.", ПозицииЗадания.Количество());
	ОбновитьВидимостьУмногоРаспределения();

КонецПроцедуры

&НаКлиенте
Процедура УбратьПозицию(Команда)

	ТекущаяПозиция = Элементы.ПозицииЗадания.ТекущиеДанные;
	Если ТекущаяПозиция <> Неопределено Тогда
		ПозицииЗадания.Удалить(ТекущаяПозиция);
		Сообщение = СтрШаблон("В составе задания %1 поз.", ПозицииЗадания.Количество());
	КонецЕсли;
	ОбновитьВидимостьУмногоРаспределения();

КонецПроцедуры

&НаСервере
Процедура ОбновитьВидимостьУмногоРаспределения()

	ОперацияПоддерживает = ТипОперации = Перечисления.ТипыОпераций.Размещение
		Или ТипОперации = Перечисления.ТипыОпераций.Перемещение;
	ЕстьТоварИлиСостав = ЗначениеЗаполнено(ТоварКарты) Или ПозицииЗадания.Количество() > 0;
	Элементы.КнопкаУмноеРаспределение.Видимость = ОперацияПоддерживает И ЕстьТоварИлиСостав;

КонецПроцедуры

&НаСервере
Функция УмноеРаспределениеНаСервере()

	Позиции = Новый Массив;
	Для Каждого Позиция Из ПозицииЗадания Цикл
		Позиции.Добавить(Новый Структура("Товар, КоличествоПлан, ЯчейкаИсточник",
			Позиция.Товар, Позиция.КоличествоПлан, Позиция.ЯчейкаИсточник));
	КонецЦикла;

	Распределение = СкладскиеОперации.УмноеРаспределение(Позиции);

	Индекс = 0;
	Для Каждого Позиция Из ПозицииЗадания Цикл
		Позиция.ЯчейкаНазначение = Распределение[Индекс].Ячейка;
		Индекс = Индекс + 1;
	КонецЦикла;

	Назначено = 0;
	Для Каждого Строка Из Распределение Цикл
		Если ЗначениеЗаполнено(Строка.Ячейка) Тогда
			Назначено = Назначено + 1;
		КонецЕсли;
	КонецЦикла;

	Если Назначено = Распределение.Количество() Тогда
		Текст = СтрШаблон("Умное распределение: назначено позиций %1.", Назначено);
	Иначе
		Текст = СтрШаблон("Распределено %1 из %2. Для остальных не нашлось свободного места.",
			Назначено, Распределение.Количество());
	КонецЕсли;

	Возврат Новый Структура("Успешно, Сообщение", Истина, Текст);

КонецФункции

#КонецОбласти

&НаСервере
Функция УправлениеЗоной3D(Зона)

	Возврат СтрШаблон("
		|<div class=""zone-heading"">
		|<h2>Зона %1</h2>
		|<div class=""zone-actions"">
		|<button type=""button"" data-camera=""left"" title=""Повернуть влево"" aria-label=""Повернуть зону %1 влево"">←</button>
		|<button type=""button"" data-camera=""right"" title=""Повернуть вправо"" aria-label=""Повернуть зону %1 вправо"">→</button>
		|<button type=""button"" data-camera=""up"" title=""Вид сверху"" aria-label=""Поднять камеру зоны %1"">↑</button>
		|<button type=""button"" data-camera=""down"" title=""Вид снизу"" aria-label=""Опустить камеру зоны %1"">↓</button>
		|<button type=""button"" data-camera=""out"" aria-label=""Отдалить зону %1"">−</button>
		|<button type=""button"" data-camera=""in"" aria-label=""Приблизить зону %1"">+</button>
		|<button type=""button"" data-camera=""reset"" aria-label=""Сбросить вид зоны %1"" title=""Сбросить вид"">↺</button>
		|<details class=""zone-settings"">
		|<summary aria-label=""Настроить цвета зоны %1"" title=""Настроить цвета"">⚙</summary>
		|<div class=""color-panel"">
		|<fieldset data-palette=""rack""><legend>Стеллаж</legend><div class=""palette-options"">%2</div></fieldset>
		|<fieldset data-palette=""box""><legend>Коробки</legend><div class=""palette-options"">%2</div></fieldset>
		|<fieldset data-palette=""text""><legend>Шрифт</legend><div class=""palette-options"">%2</div></fieldset>
		|<button type=""button"" data-reset-colors>Сбросить цвета</button>
		|</div>
		|</details>
		|</div>
		|</div>", Зона, ОбразцыПалитры3D());

КонецФункции

&НаСервере
Функция ОбразцыПалитры3D()

	Коды = СтрРазделить("3369ab,298258,bc4438,d58b23,7851a9,293340,ffffff", ",");
	Названия = СтрРазделить("Синий,Зелёный,Красный,Оранжевый,Фиолетовый,Графитовый,Белый", ",");
	Кнопки = Новый Массив;
	Для Индекс = 0 По Коды.ВГраница() Цикл
		Кнопки.Добавить("<button type='button' class='swatch' data-swatch='#" + Коды[Индекс]
			+ "' style='background-color:#" + Коды[Индекс] + "' aria-pressed='false'"
			+ " title='" + Названия[Индекс] + "' aria-label='" + Названия[Индекс] + "'></button>");
	КонецЦикла;
	Возврат СтрСоединить(Кнопки, "");

КонецФункции

&НаСервере
Функция СценарийКарты3D()

	Возврат "
		|(function () {
		|    if (window.Warehouse3D) return;
		|    const home = { yaw: 0.24, pitch: 0.16, zoom: 1 };
		|    const defaultColors = { rack: '#3369ab', box: '#3369ab', text: '#ffffff' };
		|    const scenes = new Map();
		|    let pendingAddress = '';
		|    window.getSelectedCellAddress = () => {
		|        const address = pendingAddress;
		|        pendingAddress = '';
		|        return address;
		|    };
		|    const clamp = (value, min, max) => Math.max(min, Math.min(value, max));
		|    const geometry = [
		|        [[0, 1, 2, 3], 0.87], [[5, 4, 7, 6], 0.71],
		|        [[4, 0, 3, 7], 0.70], [[1, 5, 6, 2], 0.78],
		|        [[3, 2, 6, 7], 1.15], [[4, 5, 1, 0], 0.58]
		|    ];
		|    function box(vertices, x, y, z, width, height, depth, color, id = 0) {
		|        const a = x - width / 2, b = x + width / 2;
		|        const c = y - height / 2, d = y + height / 2;
		|        const e = z + depth / 2, f = z - depth / 2;
		|        const points = [[a,c,e],[b,c,e],[b,d,e],[a,d,e],[a,c,f],[b,c,f],[b,d,f],[a,d,f]];
		|        for (const [face, light] of geometry) {
		|            const shaded = color.map(channel => Math.min(1, channel * light));
		|            for (const i of [0, 1, 2, 0, 2, 3]) vertices.push(...points[face[i]], ...shaded, id / 255);
		|        }
		|    }
		|    function rgb(hex) {
		|        return [1, 3, 5].map(offset => parseInt(hex.slice(offset, offset + 2), 16) / 255);
		|    }
		|    function buildRack(grid, colors) {
		|        const rackColor = rgb(colors.rack), orange = [1, 0.64, 0.24];
		|        const gray = [0.63, 0.69, 0.78], bin = rgb(colors.box);
		|        const lid = bin.map(channel => channel + (1 - channel) * 0.16);
		|        const vertices = [], labels = [];
		|        const cells = [...grid.querySelectorAll('.cell')];
		|        for (const x of [-4.02, 4.02]) {
		|            for (const z of [-0.87, 0.87]) {
		|                box(vertices, x, 2.46, z, 0.16, 4.92, 0.16, rackColor);
		|                box(vertices, x, 0.06, z, 0.32, 0.12, 0.30, rackColor);
		|            }
		|            box(vertices, x, 2.42, 0, 0.10, 4.55, 1.72, rackColor);
		|        }
		|        for (let level = 0; level <= 4; level++) {
		|            const y = 0.28 + level * 1.11;
		|            box(vertices, 0, y, 0, 8, 0.10, 1.78, level === 4 ? rackColor : orange);
		|        }
		|        cells.forEach((cell, index) => {
		|            const id = index + 1;
		|            const x = (index % 5 - 2) * 1.6;
		|            const y = 0.34 + (3 - Math.floor(index / 5)) * 1.11;
		|            const selected = cell.classList.contains('selected') ||
		|                Boolean(cell.control && cell.control.checked);
		|            const match = cell.classList.contains('match');
		|            const faded = grid.closest('.dim') && !match && !selected;
		|            const color = selected ? [0.30, 0.70, 0.44] : match ? [0.93, 0.76, 0.32] : gray;
		|            box(vertices, x, y + 0.50, -0.83, 1.60, 1.03, 0.09, color, id);
		|            box(vertices, x - 0.8, y + 0.50, 0, 0.045, 1.03, 1.68, gray, id);
		|            if (selected || match) {
		|                const frame = selected ? [0.23, 1, 0.40] : [1, 0.76, 0.10];
		|                for (const dx of [-0.77, 0.77]) box(vertices, x + dx, y + 0.50, 0.9, 0.045, 1, 0.06, frame, id);
		|                for (const dy of [0.02, 0.98]) box(vertices, x, y + dy, 0.9, 1.54, 0.045, 0.06, frame, id);
		|            }
		|            const occupied = !cell.classList.contains('empty');
		|            if (occupied) {
		|                box(vertices, x, y + 0.21, 0.11, 1.18, 0.42, 1.04, faded ? gray : bin, id);
		|                box(vertices, x, y + 0.44, 0.11, 1.23, 0.075, 1.08, faded ? gray : lid, id);
		|            }
		|            labels.push({
		|                address: cell.querySelector('b').textContent,
		|                quantity: occupied ? cell.querySelector('.bin').textContent : '',
		|                x, y, selected, match, faded
		|            });
		|        });
		|        return { cells, labels, vertices: new Float32Array(vertices) };
		|    }
		|    function makeScene(grid) {
		|        const camera = { ...home };
		|        const colors = { ...defaultColors };
		|        const storageKey = 'wms-rack-view-' + grid.parentElement.dataset.zone;
		|        try {
		|            const saved = JSON.parse(sessionStorage.getItem(storageKey));
		|            if (saved) {
		|                Object.assign(camera, saved.camera);
		|                Object.assign(colors, saved.colors);
		|            }
		|        } catch (_) { /* HTML documents can run without storage access. */ }
		|        function remember() {
		|            try { sessionStorage.setItem(storageKey, JSON.stringify({ camera, colors })); }
		|            catch (_) { /* Continue without storing preferences. */ }
		|        }
		|        const canvas = document.createElement('canvas');
		|        const overlay = document.createElement('canvas');
		|        const stage = document.createElement('div');
		|        const gl = canvas.getContext('webgl', { alpha: true, antialias: false });
		|        const ctx = overlay.getContext('2d');
		|        if (!gl || !ctx) return null;
		|        canvas.setAttribute('aria-label', '3D-стеллаж. Перетащите для вращения, нажмите на ячейку для выбора.');
		|        overlay.setAttribute('aria-hidden', 'true');
		|        stage.className = 'rack-stage';
		|        stage.append(canvas, overlay);
		|        const program = gl.createProgram();
		|        function compile(type, source) {
		|            const shader = gl.createShader(type);
		|            gl.shaderSource(shader, source);
		|            gl.compileShader(shader);
		|            if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(shader));
		|            gl.attachShader(program, shader);
		|            gl.deleteShader(shader);
		|        }
		|        compile(gl.VERTEX_SHADER, `
		|            attribute vec3 position;
		|            attribute vec3 color;
		|            attribute float cellId;
		|            uniform vec3 right, up, forward;
		|            uniform vec2 scale;
		|            uniform float distanceToRack;
		|            varying vec3 shade;
		|            varying float id;
		|            void main() {
		|                vec3 p = position - vec3(0., 2.46, 0.);
		|                float depth = distanceToRack - dot(p, forward);
		|                gl_Position = vec4(dot(p, right) * scale.x, dot(p, up) * scale.y,
		|                    1.01 * depth - 1., depth);
		|                shade = color;
		|                id = cellId;
		|            }`);
		|        compile(gl.FRAGMENT_SHADER, `
		|            precision mediump float;
		|            uniform bool picking;
		|            varying vec3 shade;
		|            varying float id;
		|            void main() { gl_FragColor = picking ? vec4(id, 0., 0., 1.) : vec4(shade, 1.); }`);
		|        gl.linkProgram(program);
		|        if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(program));
		|        gl.useProgram(program);
		|        gl.enable(gl.DEPTH_TEST);
		|        gl.disable(gl.DITHER);
		|        const buffer = gl.createBuffer();
		|        gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
		|        for (const [name, size, offset] of [['position', 3, 0], ['color', 3, 12], ['cellId', 1, 24]]) {
		|            const location = gl.getAttribLocation(program, name);
		|            gl.enableVertexAttribArray(location);
		|            gl.vertexAttribPointer(location, size, gl.FLOAT, false, 28, offset);
		|        }
		|        const uniform = {};
		|        for (const name of ['right', 'up', 'forward', 'scale', 'distanceToRack', 'picking']) {
		|            uniform[name] = gl.getUniformLocation(program, name);
		|        }
		|        let rack, frame = 0, settleTimer = 0, moving = false;
		|        function requestPaint() {
		|            if (frame || stage.hidden) return;
		|            frame = requestAnimationFrame(() => {
		|                frame = 0;
		|                if (!stage.hidden) scene.paint();
		|            });
		|        }
		|        function endMotion() {
		|            clearTimeout(settleTimer);
		|            settleTimer = 0;
		|            moving = false;
		|            requestPaint();
		|        }
		|        function showMotion(settle = true) {
		|            moving = true;
		|            clearTimeout(settleTimer);
		|            settleTimer = settle ? setTimeout(endMotion, 140) : 0;
		|            requestPaint();
		|        }
		|        const scene = {
		|            requestPaint,
		|            stage, canvas,
		|            update() {
		|                rack = buildRack(grid, colors);
		|                gl.bufferData(gl.ARRAY_BUFFER, rack.vertices, gl.STATIC_DRAW);
		|                requestPaint();
		|            },
		|            paint(picking = false) {
		|                const { width, height } = stage.getBoundingClientRect();
		|                if (!width || !height) return;
		|                const textRatio = Math.min(Math.max(window.devicePixelRatio || 1, 1.5), 2, 1600 / Math.max(width, height));
		|                const renderRatio = Math.min(moving ? 0.75 : 1.5, textRatio);
		|                const w = Math.max(1, Math.round(width * renderRatio));
		|                const h = Math.max(1, Math.round(height * renderRatio));
		|                const textWidth = Math.max(1, Math.round(width * textRatio));
		|                const textHeight = Math.max(1, Math.round(height * textRatio));
		|                if (canvas.width !== w || canvas.height !== h) {
		|                    canvas.width = w;
		|                    canvas.height = h;
		|                }
		|                if (!picking && (overlay.width !== textWidth || overlay.height !== textHeight)) {
		|                    overlay.width = textWidth;
		|                    overlay.height = textHeight;
		|                }
		|                const cy = Math.cos(camera.yaw), sy = Math.sin(camera.yaw);
		|                const cp = Math.cos(camera.pitch), sp = Math.sin(camera.pitch);
		|                const right = [cy, 0, -sy], up = [-sy * sp, cp, -cy * sp];
		|                const forward = [sy * cp, sp, cy * cp];
		|                const distance = 15 / camera.zoom;
		|                const fit = Math.min(2.65, 1.65 * width / height);
		|                const sx = fit * height / width, syScreen = fit;
		|                gl.viewport(0, 0, w, h);
		|                gl.clearColor(0, 0, 0, 0);
		|                gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
		|                gl.uniform3fv(uniform.right, right);
		|                gl.uniform3fv(uniform.up, up);
		|                gl.uniform3fv(uniform.forward, forward);
		|                gl.uniform2f(uniform.scale, sx * 2, syScreen * 2);
		|                gl.uniform1f(uniform.distanceToRack, distance);
		|                gl.uniform1i(uniform.picking, Number(picking));
		|                gl.drawArrays(gl.TRIANGLES, 0, rack.vertices.length / 7);
		|                if (picking) return;
		|                ctx.clearRect(0, 0, textWidth, textHeight);
		|                if (cy < 0.43) return;
		|                const [r, g, b] = rgb(colors.text);
		|                const contrast = 0.2126 * r + 0.7152 * g + 0.0722 * b > 0.55 ? '#1d2838' : '#f9fbff';
		|                const dot = (a, b) => a[0]*b[0] + a[1]*b[1] + a[2]*b[2];
		|                function write(text, x, y, z, badge, faded) {
		|                    const point = [x, y - 2.46, z];
		|                    const depth = distance - dot(point, forward);
		|                    const px = textWidth / 2 * (1 + dot(point, right) * sx * 2 / depth);
		|                    const py = textHeight / 2 * (1 - dot(point, up) * syScreen * 2 / depth);
		|                    const size = clamp(textHeight * 0.039 * 15 / depth, 9 * textRatio, 21 * textRatio);
		|                    ctx.font = '700 ' + size + 'px Segoe UI, sans-serif';
		|                    ctx.textAlign = 'center';
		|                    ctx.textBaseline = 'middle';
		|                    ctx.globalAlpha = faded ? 0.65 : 1;
		|                    if (badge) {
		|                        const width = ctx.measureText(text).width + size * 0.6;
		|                        ctx.fillStyle = contrast;
		|                        ctx.fillRect(px - width / 2, py - size * 0.66, width, size * 1.32);
		|                    } else {
		|                        ctx.strokeStyle = contrast;
		|                        ctx.lineJoin = 'round';
		|                        ctx.lineWidth = Math.max(2, size * 0.12);
		|                        ctx.strokeText(text, px, py);
		|                    }
		|                    ctx.fillStyle = colors.text;
		|                    ctx.fillText(text, px, py);
		|                    ctx.globalAlpha = 1;
		|                }
		|                for (const label of rack.labels) {
		|                    write(label.address, label.x, label.y + 0.79, 0.91, true, label.faded);
		|                    if (label.quantity) write(label.quantity, label.x, label.y + 0.22, 0.65, false, label.faded);
		|                }
		|            },
		|            pick(event) {
		|                scene.paint(true);
		|                const rect = canvas.getBoundingClientRect();
		|                const x = Math.floor((event.clientX - rect.left) * canvas.width / rect.width);
		|                const y = canvas.height - 1 - Math.floor((event.clientY - rect.top) * canvas.height / rect.height);
		|                const color = new Uint8Array(4);
		|                gl.readPixels(x, y, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, color);
		|                scene.paint();
		|                const cell = rack.cells[color[0] - 1];
		|                if (cell) selectCell(cell);
		|            },
		|            dispose() {
		|                cancelAnimationFrame(frame);
		|                clearTimeout(settleTimer);
		|                gl.deleteBuffer(buffer);
		|                gl.deleteProgram(program);
		|                const extension = gl.getExtension('WEBGL_lose_context');
		|                if (extension) extension.loseContext();
		|            }
		|        };
		|        let drag;
		|        canvas.addEventListener('mousedown', event => {
		|            if (event.button !== 0) return;
		|            event.preventDefault();
		|            drag = { x: event.clientX, y: event.clientY, yaw: camera.yaw, pitch: camera.pitch, moved: false };
		|        });
		|        document.addEventListener('mousemove', event => {
		|            if (!drag) return;
		|            if (!(event.buttons & 1)) { drag = null; endMotion(); return; }
		|            const dx = event.clientX - drag.x, dy = event.clientY - drag.y;
		|            if (Math.hypot(dx, dy) < 4 && !drag.moved) return;
		|            drag.moved = true;
		|            camera.yaw = (drag.yaw + dx * 0.012) % (2 * Math.PI);
		|            camera.pitch = clamp(drag.pitch + dy * 0.010, -0.75, 0.85);
		|            showMotion(false);
		|        });
		|        document.addEventListener('mouseup', event => {
		|            if (!drag || event.button !== 0) return;
		|            const click = !drag.moved && event.target === canvas;
		|            drag = null;
		|            if (click) scene.pick(event); else { remember(); endMotion(); }
		|        });
		|        window.addEventListener('blur', () => { if (drag) { drag = null; endMotion(); } });
		|        canvas.addEventListener('webglcontextlost', event => {
		|            event.preventDefault();
		|            stage.hidden = true;
		|            grid.classList.remove('scene-source');
		|        });
		|        function zoom(factor) {
		|            camera.zoom = clamp(camera.zoom * factor, 0.65, 1.8); remember();
		|            showMotion();
		|        }
		|        const section = grid.parentElement;
		|        const swatches = [];
		|        function markColors() {
		|            for (const { button, group, color } of swatches) {
		|                button.setAttribute('aria-pressed', String(colors[group] === color));
		|            }
		|        }
		|        for (const row of section.querySelectorAll('[data-palette]')) {
		|            const group = row.dataset.palette;
		|            for (const button of row.querySelectorAll('[data-swatch]')) {
		|                const color = button.dataset.swatch;
		|                button.addEventListener('click', () => {
		|                    colors[group] = color;
		|                    remember();
		|                    markColors();
		|                    scene.update();
		|                });
		|                swatches.push({ button, group, color });
		|            }
		|        }
		|        markColors();
		|        for (const button of section.querySelectorAll('[data-camera]')) {
		|            button.addEventListener('click', () => {
		|                const action = button.dataset.camera;
		|                const turns = { left: [-0.38, 0], right: [0.38, 0], up: [0, 0.19], down: [0, -0.19] };
		|                const turn = turns[action];
		|                if (turn) {
		|                    camera.yaw = (camera.yaw + turn[0]) % (2 * Math.PI);
		|                    camera.pitch = clamp(camera.pitch + turn[1], -0.75, 0.85);
		|                    remember();
		|                    showMotion();
		|                }
		|                if (action === 'in') zoom(1.15);
		|                if (action === 'out') zoom(1 / 1.15);
		|                if (action === 'reset') {
		|                    Object.assign(camera, home); remember();
		|                    showMotion();
		|                }
		|            });
		|        }
		|        const resetColors = section.querySelector('[data-reset-colors]');
		|        if (resetColors) resetColors.addEventListener('click', () => {
		|            Object.assign(colors, defaultColors); remember();
		|            markColors();
		|            scene.update();
		|        });
		|        return scene;
		|    }
		|    function repaint() {
		|        scenes.forEach(scene => { if (!scene.stage.hidden) scene.requestPaint(); });
		|    }
		|    function selectCell(cell) {
		|        pendingAddress = cell.dataset.address;
		|        const previous = document.querySelector('.racks .cell.selected');
		|        if (previous === cell) return;
		|        const key = cell.dataset.cellKey;
		|        const card = document.querySelector('[data-card-key=""' + key + '""]');
		|        if (!card) return;
		|        if (previous) {
		|            previous.classList.remove('selected');
		|            previous.setAttribute('aria-pressed', 'false');
		|            const oldCard = document.querySelector('[data-card-key=""' + previous.dataset.cellKey + '""]');
		|            if (oldCard) oldCard.hidden = true;
		|        }
		|        cell.classList.add('selected');
		|        cell.setAttribute('aria-pressed', 'true');
		|        card.hidden = false;
		|        updateCardPaging(true);
		|        const changedGrids = new Set([cell.closest('.grid')]);
		|        if (previous) changedGrids.add(previous.closest('.grid'));
		|        for (const grid of changedGrids) {
		|            const scene = scenes.get(grid);
		|            if (scene && !scene.stage.hidden) scene.update();
		|        }
		|    }
		|    function updateCardPaging(reset = false) {
		|        const panel = document.querySelector('.stock-card-window');
		|        const controls = document.querySelector('.card-scroll');
		|        if (!panel || !controls) return;
		|        if (reset) panel.scrollTop = 0;
		|        controls.hidden = panel.scrollHeight <= panel.clientHeight + 1;
		|        controls.querySelector('[data-card-scroll=""-1""]').disabled = panel.scrollTop < 1;
		|        controls.querySelector('[data-card-scroll=""1""]').disabled =
		|            panel.scrollTop + panel.clientHeight >= panel.scrollHeight - 1;
		|    }
		|    function showZone(zone) {
		|        for (const section of document.querySelectorAll('.racks section[data-zone]')) {
		|            section.hidden = section.dataset.zone !== zone;
		|        }
		|        for (const button of document.querySelectorAll('[data-zone-tab]')) {
		|            button.setAttribute('aria-pressed', String(button.dataset.zoneTab === zone));
		|        }
		|        try { sessionStorage.setItem('wms-active-zone', zone); }
		|        catch (_) { /* The embedded document may restrict storage. */ }
		|        refresh();
		|    }
		|    document.addEventListener('click', event => {
		|        const target = event.target;
		|        const cell = target.closest('button[data-cell-key]');
		|        if (cell) selectCell(cell);
		|        const tab = target.closest('button[data-zone-tab]');
		|        if (tab) showZone(tab.dataset.zoneTab);
		|        const page = target.closest('button[data-card-scroll]');
		|        if (page) {
		|            const panel = document.querySelector('.stock-card-window');
		|            panel.scrollTop += Number(page.dataset.cardScroll) * Math.max(1, panel.clientHeight - 24);
		|            updateCardPaging();
		|        }
		|    });
		|    function refresh() {
		|        for (const [grid, scene] of scenes) {
		|            if (!grid.isConnected) {
		|                scene.dispose();
		|                scenes.delete(grid);
		|            }
		|        }
		|        document.querySelectorAll('.racks .grid').forEach(grid => {
		|            if (grid.parentElement.hidden) return;
		|            let scene = scenes.get(grid);
		|            if (!scene && !grid.dataset.sceneUnavailable) {
		|                try { scene = makeScene(grid); } catch (error) { console.warn(error); }
		|                if (!scene) {
		|                    grid.dataset.sceneUnavailable = 'true';
		|                    return;
		|                }
		|                grid.before(scene.stage);
		|                grid.classList.add('scene-source');
		|                scenes.set(grid, scene);
		|            }
		|            if (scene && !scene.stage.hidden) scene.update();
		|        });
		|    }
		|    window.Warehouse3D = { refresh };
		|    window.addEventListener('resize', () => { repaint(); updateCardPaging(); });
		|    let initialZone = 'A';
		|    try {
		|        if (sessionStorage.getItem('wms-active-zone') === 'B') initialZone = 'B';
		|    } catch (_) { /* Use zone A when storage is unavailable. */ }
		|    showZone(initialZone);
		|    updateCardPaging();
		|    document.addEventListener('change', event => {
		|        if (event.target.classList.contains('pick')) refresh();
		|    });
		|})();";

КонецФункции
