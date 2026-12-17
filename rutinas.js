/* 365 rutinas, una por día (y una más para el 29 de febrero).
   Cada día junta tres cosas: una escena propia, una forma de respirar (16) y una forma de soltar el cuerpo (23).
   16 × 23 = 368, así que la combinación de respiración y cuerpo tampoco se repite en el año. */
const ESCENAS = [
/* enero: nieve y fiordos */`
Primera nieve|Cae la primera nieve sobre el fiordo. No hace ruido al tocar el agua.
La cabaña roja|Estás dentro de una cabaña roja junto al mar. Afuera hay frío y adentro está la chimenea.
Huellas nuevas|Caminas por nieve que nadie ha pisado. Cada paso cruje y luego se calla.
El lago helado|El lago está quieto bajo el hielo. Abajo, el agua se mueve muy despacio.
Lana gruesa|Una cobija de lana te cubre hasta los hombros. Sientes su peso parejo.
Luz de las cuatro|Son las cuatro de la tarde y el cielo ya es azul oscuro. No queda nada por hacer hoy.
Pinos cargados|Las ramas sostienen la nieve sin esfuerzo. De vez en cuando sueltan un poco.
El tren al norte|Vas en un tren nocturno. La ventana muestra montañas blancas que pasan sin prisa.
Vapor de té|Sostienes una taza caliente con las dos manos. El vapor sube derecho.
Faro en invierno|La luz del faro pasa, se va y regresa. Siempre regresa.
Renos a lo lejos|Una manada de renos cruza el valle en fila. Caminan al paso del más lento.
Hielo azul|Miras una pared de hielo azul. Tardó siglos en formarse y no tiene prisa.
Botas junto a la puerta|Dejaste las botas en la entrada. El día también se quedó ahí.
Trineo despacio|Un trineo te lleva por un camino plano. Solo oyes cómo se desliza.
Ventana con escarcha|La escarcha dibuja hojas en el vidrio. Las miras crecer.
El muelle blanco|El muelle está cubierto de nieve. El agua lo toca apenas, una y otra vez.
Sopa en la lumbre|Algo se cocina lento en la estufa. La casa entera huele a cena.
Montaña dormida|La montaña lleva miles de años en el mismo lugar. Hoy tú también te quedas quieto.
Gaviota en el poste|Una gaviota descansa sobre un poste. Esconde el pico y cierra los ojos.
Frío en la nariz|Respiras aire limpio y muy frío. Entra fresco y sale tibio.
Sol en el horizonte|El sol asoma unos minutos y pinta la nieve de rosa. Con eso basta.
Cama de madera|La cama cruje un poco al acostarte. Luego la casa queda en silencio.
Copos grandes|Caen copos grandes y lentos. Eliges uno y lo sigues hasta el suelo.
Barco pesquero|Un barco vuelve al puerto con su luz encendida. Ya llegó, ya apagó el motor.
Valle sin viento|En el valle no sopla nada. El humo de las chimeneas sube como un hilo.
Guantes tibios|Tus manos están dentro de unos guantes que se secaron junto al fuego.
Puente de madera|Cruzas un puente corto sobre un arroyo helado. Del otro lado está tu casa.
La nieve tapa todo|La nieve borra los caminos y los pendientes. Queda una hoja en blanco.
Campana lejana|Una campana suena en el pueblo. Escuchas hasta que se apaga del todo.
Búho blanco|Un búho blanco te mira desde una rama. Parpadea despacio, y tú también.
Deshielo|Una gota cae del techo, luego otra. El hielo suelta lo que ya no necesita.
`,/* febrero: casa y fuego */`
Brasas|El fuego ya bajó y quedan las brasas. Brillan más cuando respiras.
Casa en silencio|Todos duermen. Se oye el refrigerador, luego nada.
Pan en el horno|Huele a pan. Falta un rato y no hay que vigilarlo.
Lámpara baja|Queda encendida una sola lámpara. La luz apenas llega a la pared.
Sábanas limpias|Te metes entre sábanas frescas. Poco a poco toman tu temperatura.
Gato en las piernas|Un gato se enrosca en tus piernas. Ronronea al mismo ritmo que tú respiras.
Libro abierto|Dejas el libro sobre el pecho. Sube y baja contigo.
Café de olla|Una olla de barro, canela y piloncillo. El olor te lleva a una cocina conocida.
Reloj de pared|El reloj marca los segundos. Entre uno y otro hay más espacio del que parece.
Persianas cerradas|Bajas las persianas. La calle se queda afuera.
Sillón viejo|Te hundes en un sillón que ya conoce tu forma.
Leña apilada|Hay leña para todo el invierno. Nada falta esta noche.
Agua caliente|Te cae agua caliente en la nuca. Se lleva el día por la espalda.
Una mano en el pecho|Pones una mano sobre tu pecho. Sientes cómo sube y baja sin que hagas nada.
Vela sin viento|Miras la llama de una vela. Casi no se mueve.
Ropa doblada|La ropa de mañana ya está lista en la silla. Mañana puede esperar.
Techo con lluvia|Llueve sobre el techo y tú estás seco, tapado y adentro.
Mesa de madera|Pasas la mano por una mesa gastada. Cada marca ya es suave.
Radio bajito|En otro cuarto suena una radio muy bajita. No entiendes las palabras y no importa.
Cuarto a oscuras|Apagas la luz. Tus ojos descansan de todo lo que miraron.
Perro dormido|Un perro duerme junto a la cama. Suspira hondo, como si te enseñara.
Chocolate espumoso|Tienes enfrente un jarro de chocolate caliente. La espuma tarda en bajar.
Cortina que se mueve|El aire entra y la cortina se infla. Sale, y la cortina vuelve.
Llaves en su lugar|Colgaste las llaves. Ya no tienes que ir a ningún lado.
Almohada fresca|Volteas la almohada y toca tu cara el lado fresco.
Escalera conocida|Subes a tu cuarto sin prender la luz. Tus pies saben el camino.
Último pendiente|Escribes el último pendiente en un papel, lo doblas y lo guardas en un cajón.
Ceniza tibia|El fuego terminó su trabajo. La piedra sigue tibia toda la noche.
Un día de más|Este día casi nunca existe. Úsalo solo para descansar.
`,/* marzo: bosque */`
Entrada al bosque|Das el primer paso bajo los árboles. El ruido se queda atrás.
Musgo|Apoyas la palma en el musgo. Cede y te recibe.
Lluvia fina|Cae una lluvia tan fina que solo la oyes en las hojas.
Oyameles|Estás entre oyameles altos. Huele a resina y a tierra fría.
Hongos después del agua|Salieron hongos durante la noche, sin que nadie los apurara.
Tronco ancho|Te recargas en un tronco ancho. Él sostiene, tú sueltas.
Claro del bosque|Llegas a un claro. La luz cae justo donde te sientas.
Helechos|Un helecho se desenrolla. Tarda días, y así está bien.
Pájaro carpintero|Se oye un pájaro carpintero muy lejos. Toca, y espera.
Raíces|Imagina raíces que salen de tus pies y bajan. La tierra te sujeta.
Gotas en la rama|Una gota se junta en la punta de la rama. Cuando está lista, cae.
Bajo el paraguas|La lluvia suena sobre el paraguas. Debajo hay un cuarto pequeño y seco.
Camino de agujas|El suelo está cubierto de agujas de pino. Tus pasos no suenan.
Olor a tierra|Acaba de llover. Respiras ese olor y el pecho se abre.
Ardilla|Una ardilla guarda su última semilla y se mete al nido.
Nubes entre árboles|Una nube baja camina entre los troncos. Te pasa por un lado, fresca.
Cabaña del guardabosques|Hay una cabaña con una cama y una ventana. Esta noche es tuya.
Álamos|Las hojas de los álamos tiemblan con nada. Abajo, el tronco no se mueve.
Mariposas monarca|Miles de monarcas duermen colgadas de las ramas, juntas, con las alas cerradas.
Equinoccio|Hoy el día y la noche duran casi lo mismo. Inhalas y exhalas, en equilibrio.
Brote|Hay un brote verde en una rama seca. No hizo ruido al salir.
Arroyo escondido|Oyes agua antes de verla. Te sientas a escucharla sin buscarla.
Tormenta que se va|El trueno suena cada vez más lejos. Cuentas, y cada vez tarda más.
Venado|Un venado bebe agua. Levanta la cabeza, no pasa nada, sigue bebiendo.
Corteza|Tocas la corteza de un árbol viejo. Rugosa, firme, tibia del lado del sol.
Luz verde|El sol pasa por las hojas y todo se vuelve verde, hasta tu respiración.
Nido|Un nido vacío todavía guarda la forma de quien durmió ahí.
Piedra con agua|Una piedra tiene un hueco con agua de lluvia. Refleja un pedazo de cielo.
Grillos|Empieza un grillo, luego diez, luego todos. Ya es hora de dormir.
Neblina|Hay niebla y solo ves los árboles de junto. No necesitas ver más lejos.
Salida lenta|Sales del bosque sin prisa. Traes su silencio contigo.
`,/* abril: jardín */`
Jacarandas|Las jacarandas sueltan flores moradas. La banqueta amanece cubierta.
Regar las macetas|Riegas una maceta. La tierra se oscurece y bebe despacio.
Hamaca|Te acuestas en una hamaca. Se mece sola, cada vez menos.
Abeja en la lavanda|Una abeja visita la lavanda flor por flor. No se salta ninguna.
Bugambilia|Una bugambilia cubre la pared entera. El viento la mueve como agua.
Fuente del patio|En el patio hay una fuente pequeña. Suena igual toda la noche.
Espalda en el pasto|Te acuestas en el pasto. Sientes la tierra completa debajo de tu espalda.
Colibrí|Un colibrí se detiene frente a una flor. Por un segundo, todo se detiene con él.
Semilla|Una semilla descansa bajo la tierra. Dormir también es su trabajo.
Sombra de un fresno|Te cubre la sombra de un fresno. Cambia de lugar sin que la notes.
Hierbabuena|Frotas una hoja de hierbabuena entre los dedos y la hueles.
Caracol|Un caracol cruza la piedra. Lleva su casa y no lleva prisa.
Jazmín de noche|El jazmín abre cuando oscurece. Su olor entra por la ventana.
Mariposa blanca|Una mariposa se posa en tu rodilla. Te quedas quieto para que se quede.
Banca al sol|Te sientas en una banca tibia. El sol te calienta los párpados.
Nopal|Un nopal guarda agua para cuando haga falta. Tú hoy guardas descanso.
Rocío|Cada hoja tiene una gota. El sol las va apagando una por una.
Invernadero|Adentro el aire es tibio y húmedo. Los vidrios están empañados.
Viento en el trigo|El viento pasa por el trigo y lo peina. Luego lo deja como estaba.
Estanque|Hay un estanque con peces rojos. Suben, te miran y vuelven a lo hondo.
Manos en la tierra|Metes las manos en tierra suelta y fresca. Ahí dejas lo que traías en ellas.
Enredadera|La enredadera sube un poco cada noche. Nadie la ve hacerlo.
Tarde sin planes|Es una tarde sin planes. El jardín tampoco los tiene.
Limonero|Un limonero en flor perfuma toda la cuadra. Respiras hasta el fondo.
Diente de león|Soplas un diente de león. Las semillas se van sin despedirse.
Cenzontle|Un cenzontle canta desde la azotea. Cambia de canción y tú solo escuchas.
Luz entre hojas|La luz dibuja manchas en el suelo. Cambian de lugar muy despacio.
Lluvia en las macetas|Hoy no tienes que regar. El cielo se encargó.
Columpio|Te meces apenas en un columpio. Adelante al inhalar, atrás al exhalar.
Cierra el jardín|Cierras la reja del jardín. Adentro todo sigue creciendo mientras duermes.
`,/* mayo: ríos y lagos */`
Nacimiento del río|El agua brota entre dos piedras, limpia y fría. Así empieza todo río.
Canoa|Vas en una canoa. Dejas el remo y la corriente sabe a dónde ir.
Piedras redondas|El río tardó años en redondear estas piedras. Sostienes una en la mano.
Lago al amanecer|El lago es un espejo. Una onda sale de tus pies y llega a la otra orilla.
Sauce|Un sauce toca el agua con las puntas. La corriente las mueve y las regresa.
Pez lento|Un pez se queda quieto contra la corriente. Apenas mueve la cola.
Xochimilco temprano|La trajinera avanza por un canal vacío. Hay niebla y garzas.
Rana|Una rana salta al agua. Los círculos se abren hasta desaparecer.
Cascada a lo lejos|Oyes una cascada detrás de los árboles. Su ruido tapa todos los demás.
Pies en el agua|Metes los pies en el río. El agua los rodea y sigue su camino.
Hoja en la corriente|Pones una preocupación sobre una hoja. El río se la lleva y no la sigues.
Lirios|Los lirios flotan sin hacer nada. Eso los sostiene.
Puente de piedra|Miras el río desde un puente. El agua pasa y tú te quedas.
Libélula|Una libélula se detiene sobre un junco. El junco ni se entera.
Agua profunda|En la superficie hay olas pequeñas. Abajo todo está quieto.
Garza|Una garza espera en una pata. Nadie sabe esperar mejor.
Remanso|El río se ensancha y se calma. Aquí hasta las hojas se detienen.
Lluvia sobre el lago|Cada gota abre un círculo. Se tocan, se cruzan y se borran.
Cenote|Flotas boca arriba en un cenote. Arriba hay un círculo de cielo.
Aguas termales|El agua caliente te cubre hasta los hombros. Pesas menos aquí.
Barca amarrada|Una barca duerme amarrada al muelle. Se mece y la cuerda la cuida.
Tortuga|Una tortuga sube a un tronco, estira el cuello y cierra los ojos.
Orilla de arena|El río deja arena fina en la curva. Ahí te acuestas.
Luna en el agua|La luna flota partida en pedazos. Cuando el agua se calma, se junta.
Pescador|Un pescador mira su línea. No le importa si hoy no pica nada.
Pátzcuaro de noche|Unas lanchas con velas cruzan el lago. Sus luces tiemblan y avanzan.
Molino de agua|La rueda gira con el río. Toma agua, sube, suelta, baja.
Juncos|El viento dobla los juncos hasta el agua. Luego se enderezan solos.
Delta|El río llega casi al mar y se reparte en muchos brazos. Ya no tiene prisa.
Cielo en el lago|No distingues dónde acaba el lago y empieza el cielo. Flotas en medio.
Agua dulce|Bebes agua fresca con las manos. Sientes cómo baja.
`,/* junio: montaña */`
Primer mirador|Te sientas en el primer mirador. Ya puedes soltar la mochila.
Aire ligero|El aire de arriba es ligero y limpio. No hay que jalarlo, entra solo.
Los volcanes|El Izta descansa acostada bajo la nieve. El Popo la cuida desde junto.
Camino en zigzag|El camino sube en curvas suaves. Nunca hay que subir de golpe.
Águila|Un águila gira sin mover las alas. El aire hace el trabajo.
Refugio de montaña|Llegas al refugio. Hay una cama, una cobija y nada más que hacer.
Nubes abajo|Las nubes quedaron debajo de ti. El ruido también.
Roca tibia|Te acuestas en una roca que guardó el sol de todo el día.
Cabras|Unas cabras cruzan la ladera. Prueban cada piedra antes de pisar.
Eco|Dices tu nombre en voz baja. La montaña te lo devuelve más suave.
Flores de altura|Entre las piedras crecen flores pequeñas. Les basta con poco.
Viento de la cumbre|El viento pasa y se lleva lo que ya no cargas.
Campamento|Tu casa de campaña está lista. La tela se mueve apenas con el aire.
Fogata|Alguien echa una rama a la fogata. Las chispas suben y se confunden con estrellas.
Lago de altura|Arriba hay un lago sin nombre. Solo lo mueven las nubes que refleja.
Paso corto|Das pasos cortos y parejos. La cima llega sola.
Sombra de la montaña|La sombra de la montaña cubre el valle como una cobija.
Nieve de verano|Queda un pedazo de nieve a la sombra. Se derrite sin preocuparse.
Manantial|Escuchas un manantial. El agua sale igual de día que de noche.
Tarde larga|Es una de las tardes más largas del año. Por fin llega su noche.
Sol de medianoche|En el norte de Noruega hoy el sol no se mete. Se recuesta en el horizonte y descansa.
Ladera verde|Ruedan sombras de nubes por la ladera. Las sigues con la mirada.
Piedra sobre piedra|Apilas cinco piedras. Cada una encuentra su equilibrio.
Rebaño|Las ovejas se juntan para dormir. Se oye una campanita y luego nada.
Niebla en el paso|La niebla cruza el paso de la montaña. Esperas sentado a que se abra.
Ventana del refugio|Desde la cama ves la cumbre. Se va poniendo azul.
Bajada|Bajas sin prisa. Las rodillas sueltas, los hombros sueltos.
Luces del valle|Abajo se prenden las luces del pueblo. Una de esas casas es la tuya.
Luciérnagas|Miles de luciérnagas prenden y apagan juntas entre los árboles.
La montaña respira|Miras la montaña y respiras con ella. Es la más lenta de las dos.
`,/* julio: mar */`
Orilla|Una ola llega, se extiende y regresa. Detrás ya viene otra.
Arena tibia|Te acuestas en la arena. Toma la forma de tu espalda.
Velero|Un velero cruza sin motor. Avanza con lo que el viento le da.
Ballena|Una ballena sube, suelta el aire y vuelve a lo hondo sin prisa.
Caracol de mar|Te pones un caracol en el oído. Suena a tu propia respiración.
Marea baja|El mar se retira y deja la arena lisa. Nada quedó escrito.
Mar que brilla|Mueves la mano en el agua y se prende de azul. Luego se apaga.
Palmeras|Las palmeras se doblan con la brisa. Nunca pelean con ella.
Boya|Una boya sube y baja en el mismo lugar. Está bien amarrada.
Tortuga marina|Una tortuga regresa al mar. Cada paso pesa menos.
Muelle largo|Caminas hasta la punta del muelle. Ya no hay a dónde más ir.
Espuma|La espuma se deshace sobre la arena. Escuchas cómo truena bajito.
Medusa|Una medusa se abre y se cierra. Así se mueve por todo el océano.
Hamaca frente al mar|La hamaca se mece al mismo ritmo que las olas.
Mar de noche|No ves el mar, solo lo oyes. Con eso sabes que está ahí.
Isla pequeña|En esta isla no hay relojes. El día acaba cuando te da sueño.
Delfines|Unos delfines pasan de largo. Suben a respirar casi al mismo tiempo.
Farero|Alguien cuida el faro toda la noche. Tú puedes dormir.
Coral|Abajo, los peces se acomodan entre los corales para dormir.
Sal en la piel|Sales del mar y el aire te seca. Queda un poco de sal y mucho sueño.
Concha lisa|Pasas el dedo por dentro de una concha. No tiene ninguna esquina.
Lluvia en el mar|Llueve sobre el mar. El agua vuelve al agua.
Cangrejo|Un cangrejo tapa la entrada de su cueva con arena. Hasta mañana.
Barco de papel|Dejas ir un barco de papel con lo que te preocupa adentro.
Nutria de mar|Una nutria duerme flotando, envuelta en algas para no irse lejos.
Atardecer largo|El sol toca el agua y se derrite. El naranja tarda mucho en irse.
Redes al sol|Las redes cuelgan al sol. Hoy no hay nada que atrapar.
Mantarraya|Una mantarraya pasa como volando bajo el agua. Un solo movimiento le alcanza.
Séptima ola|Cuentas siete olas. En la séptima sueltas los hombros.
Flotar|Flotas boca arriba con los oídos bajo el agua. Solo oyes tu respiración.
Horizonte|Miras la línea donde acaba el mar. Tus ojos descansan a lo lejos.
`,/* agosto: desierto y estrellas */`
Dunas|El viento mueve las dunas un grano a la vez.
Cielo sin ciudad|Lejos de la ciudad aparecen miles de estrellas. Siempre estuvieron ahí.
Saguaro|Un saguaro de cien años está de pie en la noche. Ha visto pasar miles como esta.
Vía Láctea|Una franja de luz cruza el cielo. Te acuestas justo debajo.
Arena fría|De noche la arena se enfría. Hundes las manos y encuentras calor.
Vega|Arriba de ti brilla Vega, blanca y fija. Respiras mirándola.
Zorro del desierto|Un zorro se enrosca y se tapa la nariz con la cola.
Silencio completo|Es un silencio tan grande que alcanzas a oír tu respiración.
Caravana|Una caravana camina de noche para evitar el calor. El paso es siempre igual.
Oasis|Llegas al agua y a la sombra. Ya no hay que seguir.
Cobija en el suelo|Pones una cobija en el suelo y esperas a que salgan las estrellas. Esperar también descansa.
Perseidas|Pasa una estrella fugaz, y después otra. No tienes que pedir nada.
Estela|La luz de un meteoro se queda un instante y se borra. Así se van los pensamientos.
Triángulo de verano|Vega, Altair y Deneb forman un triángulo enorme. Lo recorres con la vista, sin prisa.
Telescopio|Miras Saturno por un telescopio. Flota, callado, con todos sus anillos.
Pueblo de piedra|Un pueblo de piedra duerme entre cerros. Solo se oye el viento en las calles.
Luz vieja|La luz que ves salió de su estrella hace siglos. Nada de hoy es tan urgente.
Azotea|Estás en la azotea con una cobija. La ciudad suena lejos, como el mar.
Satélite|Un punto de luz cruza el cielo en línea recta. Lo despides en el horizonte.
Rocas que se enfrían|Las rocas truenan bajito al enfriarse. El desierto también se acomoda.
El Cisne|El Cisne vuela sobre la Vía Láctea con las alas abiertas. Nunca aterriza.
Lagartija|Una lagartija se mete bajo su piedra. Cabe perfecto.
Luna sobre la arena|La luna llena las huellas de sombra. Las tuyas terminan donde descansas.
Aire de madrugada|A las tres de la mañana el aire está quieto. No se mueve ni una hoja.
Tu constelación|Unes cinco estrellas y les pones nombre. Esa figura es solo tuya.
Observatorio|La cúpula gira muy lento para seguir una estrella. Alguien más vigila el cielo hoy.
Flor de una noche|Hay una flor de cactus que abre una sola noche. La tienes enfrente.
Planetas|Cada planeta sigue su camino sin que nadie lo empuje.
Polvo de estrellas|Lo que te forma estuvo antes en una estrella. Hoy descansa acostado.
Cometa|Un cometa tarda décadas en volver. No le preocupa llegar tarde.
La más tenue|Escoges la estrella más tenue que alcances a ver. Te quedas con ella.
`,/* septiembre: campo y temporal */`
Milpa|La milpa ya está alta. Las hojas se rozan y suenan a papel.
Lluvia de las seis|Llueve a la hora de siempre. Se oscurece, se refresca, se calma todo.
Comal|Huele a tortillas recién hechas. Alguien aplaude la masa en la cocina.
Charco|Un charco guarda el cielo entero. Lo rodeas para no romperlo.
Trueno lejano|Del otro lado de los cerros llueve. Aquí solo llega el olor.
Mezquite|Un burro espera bajo un mezquite. Mueve una oreja y sigue soñando.
Empedrado mojado|Caminas por un empedrado mojado. Los faroles se reflejan en cada piedra.
Portales|Te sientas bajo los portales a ver llover. No hay a dónde correr.
Maguey|El maguey tarda años en florecer. Crece a su ritmo, sin reloj.
Sarape|Un sarape te cubre los hombros. Pesa lo justo.
Tormenta en los cerros|Ves la tormenta sobre los cerros. Está lejos y se mueve hacia el otro lado.
Agua en la teja|El agua corre por las tejas y cae en hilo, siempre en el mismo lugar.
Sapos|Con la lluvia salieron los sapos. Cantan todos a la vez y luego callan.
Cielo lavado|Paró de llover. El cielo quedó limpio y hondo.
Música a lo lejos|Se oye música muy lejos. Tú ya estás en tu cama.
Globo de papel|Un globo de papel sube con su luz. Lo miras hasta que parece una estrella más.
Pan dulce|Una concha y un vaso de leche tibia. La noche no pide más.
Vereda|Sigues una vereda que otros ya caminaron. Solo hay que seguirla.
Rebozo|Un rebozo te mece de un lado al otro, cada vez más despacio.
Maíz secándose|Las mazorcas cuelgan al aire. Se secan solas, sin que nadie las apure.
Luna amarilla|Imagina una luna grande y amarilla. Sube tan despacio que no lo notas.
Cambio de estación|La noche empieza a ganarle al día. Cada tarde hay un poco más para descansar.
Copal|Se quema un poco de copal. El humo sube y se abre.
Gallinas dormidas|Las gallinas ya se subieron a dormir. Se acomodan y no se mueven.
Pozo|Dejas caer una piedrita en un pozo. Escuchas hasta el fondo.
Cerca de piedra|Una cerca de piedra recorre la loma. Cada piedra descansa en otra.
Nube que se deshace|Escoges una nube. Cuando la vuelves a mirar, ya no está.
Jarro de barro|Bebes agua de un jarro de barro. Sabe a tierra mojada.
Caballo en el potrero|Un caballo duerme de pie bajo la luna. No necesita nada más.
Última lluvia|Es de las últimas lluvias del año. La escuchas completa.
`,/* octubre: otoño */`
Primera hoja|Cae la primera hoja. Da vueltas y no le importa dónde llega.
Suéter|Sacas el suéter del cajón. Huele a guardado y a casa.
Viento en los árboles|El viento suena como el mar. Viene, crece y se va.
Montón de hojas|Te acuestas en un montón de hojas secas. Crujen y luego callan.
Calabaza en tacha|Se cuece con canela y piloncillo toda la tarde. No hay que moverle.
Gansos|Una fila de gansos cruza hacia el sur. Se turnan para ir al frente.
Luz dorada|A esta hora todo se pone dorado. Dura poco y la miras completa.
Silla en el porche|Te sientas en el porche con una cobija. La tarde hace lo suyo.
Nuez|Una nuez guarda todo adentro, bien cerrada. Tú también puedes guardarte.
Camino naranja|El camino se pierde entre árboles naranjas. Hoy no tienes que ver a dónde va.
Papalote|Sueltas hilo y el papalote sube. Luego sueltas también el hilo.
Claridad|Imagina que la luna ilumina todo el cuarto sin despertarte.
Erizo|Un erizo se hace bola entre las hojas. Adentro está blando y tibio.
Primer fuego|Prendes el primer fuego de la temporada. Tarda en agarrar y luego se queda.
Manzanas|Una canasta de manzanas perfuma la cocina entera.
Viento afuera|El viento empuja la ventana. Adentro no se mueve nada.
Árbol desnudo|El árbol soltó todo lo que tenía. Sigue siendo el mismo árbol.
Carta sin enviar|Escribes una carta con todo lo que pensaste hoy. Cierras el sobre.
Oso|Un oso revisa su cueva. Ya casi es tiempo de dormir largo.
Atole|El atole está muy caliente. Le soplas despacio, y soplar te calma.
Oriónidas|Estas noches pasan meteoros cerca de Orión. Basta con mirar hacia arriba.
Tapete de hojas|Caminas sobre hojas rojas y amarillas. Arrastras un poco los pies.
Reloj sin cuerda|Dejas que el reloj se quede sin cuerda. El silencio que sigue es tuyo.
Biblioteca|Estás en una biblioteca de noche. Miles de historias, todas calladas.
Telaraña|Una telaraña con rocío aguanta el viento porque cede.
Piano en otra casa|Alguien toca el piano en otra casa. Una nota a la vez.
Bruma|La bruma cubre el campo hasta la rodilla. Caminas como sobre nubes.
Bolsillos|Vacías un bolsillo, luego el otro. Ya no cargas nada.
Ventana del camión|Vas en un camión de noche, recargado en la ventana. Otro maneja.
Campo de cempasúchil|El campo entero es naranja. El olor llega antes que el color.
Velas en la calle|Hay velas encendidas a lo largo de la calle. Marcan el camino a casa.
`,/* noviembre: niebla y luna */`
Papel picado|El papel picado se mueve con el aire. Suena como lluvia seca.
Flama pequeña|Una flama pequeña alumbra todo el cuarto. No hace falta más luz.
Niebla en el puerto|La niebla cubre el puerto. Los barcos esperan amarrados.
Cielo sin luna|Imagina un cielo sin luna. La oscuridad también abriga.
Paredes gruesas|Las paredes de adobe guardan el silencio y el calor.
Cueva|En la cueva cae una gota cada tanto. Lleva mil años con la misma paciencia.
Estorninos|Miles de pájaros dibujan una nube que se dobla. Luego bajan todos a dormir.
Luna delgada|Imagina una luna apenas como una uña. Con eso tiene para empezar.
Farolero|Alguien apaga los faroles de la calle uno por uno. El último es el tuyo.
Vidrio empañado|Soplas el vidrio y se empaña. Dibujas un círculo y se borra.
Abrigo pesado|Te quitas el día como un abrigo pesado. Lo cuelgas y te alejas.
Jardín de grava|Alguien peinó la grava en líneas curvas. Las recorres con los ojos.
Búho en el árbol|Un búho pregunta desde el árbol. Nadie tiene que contestar.
Media luna|Imagina media luna encendida. La otra mitad descansa.
Tren de medianoche|Oyes un tren muy lejos. Va hacia algún lugar y tú ya llegaste.
Cuenco|Un cuenco de metal suena una vez. Sigues el sonido hasta que se acaba.
Leónidas|Estas noches cruzan meteoros desde Leo. Son polvo, y aun así brillan.
Manto de nubes|Las nubes bajan y tapan la ciudad. Todo baja la voz.
Terciopelo|La noche es suave como tela. Te la echas encima.
Chimeneas|De cada casa sale un hilo de humo. Adentro alguien ya se durmió.
Luz en el piso|Un rectángulo de luz avanza por el piso. Tarda toda la noche en cruzar.
Tinta|Una gota de tinta cae en agua clara. Se abre en nubes y se aquieta.
Estación vacía|Una estación sin gente, con una banca y un farol. Hoy no sale ningún tren.
Puerta cerrada|Cierras la puerta con cuidado. Del otro lado se quedan las voces.
Tejido|Alguien teje junto a ti. Un punto, otro punto, otro punto.
Halo|Imagina un halo grande y pálido alrededor de la luna. Cabes entero adentro.
Arroz con leche|Se hace a fuego bajo, moviendo en círculos. Huele a canela.
Cajón|Abres un cajón, metes el ruido del día y lo cierras.
Luna completa|Imagina la luna completa. No le falta nada, a ti tampoco.
Último faro|El barco apaga sus luces. Quedan solo el faro y el agua.
`,/* diciembre: noche larga y auroras */`
Primera aurora|Una línea verde aparece sobre la montaña. Se estira y empieza a moverse.
Cortina de luz|La aurora cuelga como una cortina. La mueve un viento que no sientes.
Tromsø|El pueblo apagó sus luces para ver el cielo. Nadie habla.
Reno dormido|Un reno duerme echado en la nieve. Su aliento hace una nube pequeña.
Osa Mayor|Siete estrellas forman un cazo. Se inclina despacio y vacía la noche.
La Estrella Polar|Todo el cielo gira y una estrella se queda quieta. Esta noche eres esa estrella.
Casiopea|Cinco estrellas dibujan una W. La sigues con la respiración: baja, sube, baja, sube.
Islas Lofoten|Casas rojas al pie de montañas negras. En todas hay una luz prendida.
Techo de vidrio|Duermes en una cabaña con techo de vidrio. El cielo entero es tu lámpara.
Noche polar|Aquí el sol no sale en semanas. Nadie tiene prisa por levantarse.
El Dragón|El Dragón rodea a la Osa Menor toda la noche. La cuida sin tocarla.
Luces del árbol|Las luces del árbol prenden y apagan en el cuarto oscuro.
Gemínidas|Estas noches cruzan meteoros desde Géminis. Te tapas bien y miras.
Aurora en el fiordo|El verde del cielo también está en el agua. Te quedas en medio.
Ponche|Un ponche caliente de tejocote y canela. El calor baja hasta los pies.
Lejos de todo|Estás tan al norte que el camino se acaba. Aquí termina también el día.
Nieve callada|La nieve absorbe cualquier ruido. Hasta tus pensamientos suenan más bajito.
Las Pléyades|Un puñado de estrellas muy juntas, como si se dieran calor.
Farol en la nieve|Un farol hace un círculo tibio en la nieve. Entras en él y te sientas.
Capella|Una estrella amarilla brilla en lo alto. Su luz salió hace más de cuarenta años.
La noche más larga|Es una de las noches más largas del año. Tienes de sobra para dormir.
Vuelve la luz|Los días empiezan a crecer unos segundos. No tienes que empujarlos.
Después de la posada|Ya se fueron todos y quedó el olor a ponche. Apagas la última luz.
Nochebuena|Es una noche tranquila. Nada más falta que descanses.
Mañana sin prisa|Nadie te espera temprano. El cuerpo lo sabe y se afloja.
Cobija doble|Te echas otra cobija encima. El frío se queda afuera.
Orión|Orión se recuesta sobre el horizonte. Tres estrellas en fila son su cinturón.
Huellas que se borran|La nieve cubre las huellas del año, una por una.
Aurora violeta|Hoy la aurora tiene orillas violetas. Se enrosca y se desdobla.
El cielo completo|Ves todas las estrellas a la vez. No tienes que contar ninguna.
Cierre del año|Trescientas sesenta y cinco noches. Esta la cierras con una exhalación larga.
`].map(m => m.trim().split('\n').map(l => l.split('|')));

/* Formas de respirar. Cada paso es [palabra, segundos, tamaño del círculo].
   Todas suaves: ninguna pausa pasa de 4 segundos y casi siempre se suelta más lento de lo que se toma. */
const _I = (s, w = 'Inhala') => [w, s, 1], _E = (s, w = 'Exhala') => [w, s, 0], _H = (s, up, w = 'Espera') => [w, s, up];
const _rep = (n, c) => Array.from({ length: n }, () => c).flat();
const RESPIRA = [
  ['Exhalación larga', 'Suelta el aire más lento de lo que entra.', _rep(15, [_I(4), _E(6)])],
  ['Cuadrada', 'Cuatro tiempos iguales, como recorrer un cuadro.', _rep(9, [_I(4), _H(4, 1), _E(4), _H(4, 0)])],
  ['Suspiro doble', 'Inhala, toma un poquito más y suelta todo.', _rep(12, [['Inhala', 3, .8], ['Un poco más', 1.5, 1], _E(7.5)])],
  ['Ola', 'Sube, se queda un momento arriba y baja.', _rep(12, [_I(4), _H(2, 1), _E(6)])],
  ['Pareja', 'El mismo tiempo para entrar y para salir.', _rep(15, [_I(5), _E(5)])],
  ['Escalera', 'Cada exhalación dura un poco más que la anterior.', _rep(3, [4, 5, 6, 7, 8].flatMap(s => [_I(4), _E(s)]))],
  ['Zumbido', 'Al exhalar haz un «mmm» muy bajito, con la boca cerrada.', _rep(13, [_I(4), _E(7, 'Mmm')])],
  ['Cuenta regresiva', 'Cuenta tus exhalaciones de quince a uno.', Array.from({ length: 15 }, (_, i) => [_I(4), _E(6, 'Exhala ' + (15 - i))]).flat()],
  ['El doble', 'El aire tarda el doble en salir que en entrar.', _rep(12, [_I(4), _E(8)])],
  ['Triángulo', 'Tres lados: entra, espera y sale.', _rep(11, [_I(4), _H(4, 1), _E(6)])],
  ['Apenas una vela', 'Junta los labios y suelta el aire como si apenas movieras una flama.', _rep(13, [_I(4), _E(7, 'Sopla suave')])],
  ['Nariz alterna', 'Con un dedo tapa un lado de la nariz y cambia cuando te diga.', _rep(7, [_I(4, 'Entra por la izquierda'), _E(6, 'Sale por la derecha'), _I(4, 'Entra por la derecha'), _E(6, 'Sale por la izquierda')])],
  ['Vientre', 'Pon una mano en el abdomen y deja que suba y baje.', _rep(12, [_I(5, 'Sube el vientre'), _E(7, 'Baja el vientre')])],
  ['Pausa abajo', 'Al terminar de soltar, quédate un momento sin hacer nada.', _rep(12, [_I(4), _E(6), _H(2, 0, 'Descansa')])],
  ['Marea', 'Empieza corta y se va haciendo larga.', [[3, 4], [3, 4], [3, 5], [4, 5], [4, 5], [4, 6], [4, 6], [4, 7], [5, 7], [5, 7], [5, 8], [5, 8], [5, 8], [5, 8]].flatMap(([a, b]) => [_I(a), _E(b)])],
  ['Suspiro', 'Exhala con la boca abierta, con un «ahh» largo y bajito.', _rep(14, [_I(4), _E(6.5, 'Ahh')])],
];

/* Formas de soltar el cuerpo, en cuatro tiempos */
const SUELTA = [
  ['De los pies a la cabeza', 'Siente tus pies. Déjalos caer hacia los lados.', 'Afloja las rodillas y las piernas. Que la cama las cargue.', 'Suelta el abdomen, el pecho y los hombros.', 'Afloja la cara y deja que la cabeza pese.'],
  ['Aprieta y suelta', 'Cierra los puños. Ahora ábrelos.', 'Sube los hombros a las orejas. Déjalos caer.', 'Arruga toda la cara. Ahora déjala lisa.', 'Aprieta las piernas un momento. Suéltalas.'],
  ['Manos pesadas', 'Tu mano derecha pesa cada vez más.', 'Tu mano izquierda también se hunde.', 'El peso sube por los brazos.', 'Ya no tienes que sostener nada.'],
  ['Calor que baja', 'Imagina calor en el centro del pecho.', 'Baja despacio por los brazos hasta las palmas.', 'Llega al abdomen y a las piernas.', 'Tus pies ya están tibios.'],
  ['Tres sonidos', 'Busca tres sonidos, del más lejano al más cercano.', 'Nota dos lugares donde tu cuerpo toca la cama.', 'Busca un olor, aunque sea muy leve.', 'Deja que todo siga ahí sin hacer nada.'],
  ['Tres cosas buenas', 'Recuerda algo bueno de hoy, aunque sea chiquito.', 'Recuerda a alguien que te trató bien.', 'Recuerda algo que hiciste bien.', 'Quédate con la que más te guste.'],
  ['Escalones', 'Bajas por una escalera cómoda. Diez, nueve, ocho.', 'Siete, seis, cinco. Cada escalón pesa menos.', 'Cuatro, tres, dos.', 'Uno. Ya estás abajo y todo está en calma.'],
  ['Cara suave', 'Separa un poco los dientes.', 'Deja la lengua quieta, lejos del paladar.', 'Alisa la frente, como si alguien te pasara la mano.', 'Los ojos descansan hacia adentro.'],
  ['Hojas en el río', 'Si llega un pensamiento, ponlo sobre una hoja.', 'Mira cómo se lo lleva el agua.', 'Llega otro. También tiene su hoja.', 'El río sigue y tú te quedas en la orilla.'],
  ['Hombros', 'Nota dónde están tus hombros.', 'Bájalos un poco.', 'Bájalos otro poco.', 'Ahí se quedan.'],
  ['Una sola palabra', 'Elige una palabra tranquila, como «calma».', 'Dila en silencio cada vez que sueltas el aire.', 'Dila más lento.', 'Ahora deja que se apague sola.'],
  ['Lugar seguro', 'Piensa en un lugar donde siempre te sientes bien.', 'Mira de qué color es la luz ahí.', 'Escucha qué se oye.', 'Quédate. Nadie te va a mover.'],
  ['Espalda', 'Siente cada parte de tu espalda que toca la cama.', 'Afloja la parte de abajo.', 'Afloja el espacio entre los hombros.', 'Deja que la cama te sostenga.'],
  ['Diez estrellas', 'Cuenta diez estrellas imaginarias, una por una.', 'Que cada una aparezca despacio.', 'Si pierdes la cuenta, empieza otra vez.', 'No hay que llegar a ningún número.'],
  ['Buenos deseos', 'Piensa: que yo descanse bien.', 'Piensa en alguien que quieres: que descanse bien.', 'Piensa en alguien con quien casi no hablas: que descanse bien.', 'Y otra vez tú: que descanse bien.'],
  ['Párpados', 'Tus párpados pesan. Déjalos bajar a la mitad.', 'Nota lo agradable que es cerrarlos.', 'Tus ojos ya no tienen nada que buscar.', 'Déjalos así.'],
  ['Guardar el día', 'Repasa tu día como una película rápida.', 'Detente en un momento tranquilo.', 'Lo que faltó puede esperar a mañana.', 'Termina la película y apaga la pantalla.'],
  ['Cuerpo de arena', 'Imagina que estás lleno de arena tibia.', 'Se sale despacio por los dedos de los pies.', 'Tus brazos quedan ligeros y vacíos.', 'Queda solo tu respiración.'],
  ['Media sonrisa', 'Levanta apenas las orillas de la boca.', 'Lleva esa sonrisa a los ojos.', 'Llévala al pecho.', 'Ya puedes soltarla.'],
  ['Del ruido al silencio', 'Escucha el sonido más lejano que puedas.', 'Ahora uno dentro de tu cuarto.', 'Ahora tu propia respiración.', 'Y el silencio entre una y otra.'],
  ['Cuello y mandíbula', 'Gira la cabeza un poco a la derecha.', 'Un poco a la izquierda.', 'Regresa al centro y afloja la mandíbula.', 'Deja que el cuello descanse.'],
  ['Dar las gracias', 'Agradécele a tus ojos lo que vieron hoy.', 'Agradécele a tus manos lo que hicieron.', 'Agradécele a tus piernas haberte traído.', 'Dales la noche libre.'],
  ['No hacer nada', 'Durante un minuto no hay nada que lograr.', 'No corrijas tu respiración.', 'No busques dormirte.', 'Solo quédate aquí.'],
];
const LLEGA = ['Acomódate. Nadie necesita nada de ti ahora.', 'Acuéstate boca arriba o de lado, como te guste.', 'Baja los hombros y suelta el aire que traías.', 'Apoya bien la cabeza.', 'Respira una vez como quieras.', 'Recarga el teléfono y descansa los brazos.', 'Quédate aquí unos minutos. Lo demás espera.', 'Afloja las manos.', 'Suelta la mandíbula.'];
const CIERRA = ['Deja el teléfono y descansa.', 'Ya puedes soltar el teléfono.', 'Pon el teléfono boca abajo y duerme.', 'No hay nada más que hacer hoy.', 'Quédate así. El sueño llega solo.', 'Cierra los ojos, ya terminaste.', 'Suelta el teléfono, lo demás es de mañana.'];

/* La rutina de una fecha: el día empieza a las 6 am, para que de madrugada siga siendo la misma noche */
function rutina(t) {
  const d = new Date(t - 6 * 3600000), m = d.getMonth(), n = d.getDate(), leap = m === 1 && n === 29;
  let i = n - 1; for (let k = 0; k < m; k++) i += k === 1 ? 28 : ESCENAS[k].length;
  if (leap) i = 365;
  const [tit, esc] = ESCENAS[m][n - 1], r = RESPIRA[i % 16], s = SUELTA[i % 23];
  const pasos = [{ f: 0, s: 8, line: LLEGA[i % 9], o: .35 }, { f: 0, s: 12, line: esc, o: .5 }];
  let seg = 0; const cada = [r[1], '', esc, ''];
  for (const [w, sec, o] of r[2]) { pasos.push({ f: 1, s: sec, w, o, line: cada[seg < 24 ? 0 : seg < 60 ? 1 : seg < 90 ? 2 : 3] }); seg += sec; }
  for (let k = 1; k < 5; k++) for (const [sec, o] of [[5, .85], [8, .3]]) pasos.push({ f: 2, s: sec, o, line: s[k] });
  return { i, num: leap ? 'Rutina extra' : `Rutina ${i + 1} de 365`, tit, esc, resp: r[0], como: r[1], suelta: s[0], pasos, seg: pasos.reduce((a, p) => a + p.s, 0), cierre: CIERRA[i % 7], key: `${d.getFullYear()}-${String(m + 1).padStart(2, '0')}-${String(n).padStart(2, '0')}` };
}
