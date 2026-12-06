const SESSION_STORAGE_KEY = "urequest.session.v1";
const INSTITUTIONAL_EMAIL = /^[a-z0-9._%+-]+@autonoma\.edu\.co$/i;

const UAM_COORDS = [5.0689, -75.5028];

function showMessage(element, message, isError) {
    if (!element) return;
    element.textContent = message;
    element.classList.toggle("mensaje-error", Boolean(isError));
    element.classList.toggle("mensaje-exito", Boolean(message) && !isError);
}

function initAuthenticationPage() {
    const loginForm = document.getElementById("form_login");
    const registerForm = document.getElementById("form_registro");
    const message = document.getElementById("mensaje_auth");
    const title = document.getElementById("titulo_auth");

    const storedSession = sessionStorage.getItem(SESSION_STORAGE_KEY);
    if (storedSession) {
        try {
            const existingUser = JSON.parse(storedSession);
            if (existingUser && INSTITUTIONAL_EMAIL.test(existingUser.correo || "")) {
                window.location.replace("index.html");
                return;
            }
        } catch (e) {
            sessionStorage.removeItem(SESSION_STORAGE_KEY);
        }
    }

    function showForm(mode) {
        const registering = mode === "register";
        loginForm.hidden = registering;
        registerForm.hidden = !registering;
        title.textContent = registering ? "Crea tu cuenta URequest" : "Bienvenido a URequest";
        showMessage(message, "", false);
    }

    document.getElementById("mostrar_registro").addEventListener("click", () => showForm("register"));
    document.getElementById("mostrar_login").addEventListener("click", () => showForm("login"));

    loginForm.addEventListener("submit", async (event) => {
        event.preventDefault();
        const formData = new FormData(loginForm);
        const correo = String(formData.get("correo") || "").trim().toLowerCase();
        const password = String(formData.get("password") || "");

        try {
            const response = await fetch("/api/login", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ correo, password })
            });
            const data = await response.json();
            if (!response.ok) throw new Error(data.error || "No se pudo iniciar sesión.");

            sessionStorage.setItem(SESSION_STORAGE_KEY, JSON.stringify(data));
            window.location.replace("index.html");
        } catch (error) {
            showMessage(message, error.message, true);
        }
    });

    registerForm.addEventListener("submit", async (event) => {
        event.preventDefault();
        const formData = new FormData(registerForm);
        const nombre = String(formData.get("nombre") || "").trim();
        const correo = String(formData.get("correo") || "").trim().toLowerCase();
        const carrera = String(formData.get("carrera") || "").trim();
        const password = String(formData.get("password") || "");

        try {
            const response = await fetch("/api/registro", {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ nombre, correo, carrera, password, telefono: "" })
            });
            const data = await response.json();
            if (!response.ok) throw new Error(data.error || "No se pudo crear la cuenta.");

            sessionStorage.setItem(SESSION_STORAGE_KEY, JSON.stringify(data));
            window.location.replace("index.html");
        } catch (error) {
            showMessage(message, error.message, true);
        }
    });
}

function normalizeText(value) {
    return String(value || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
}

function formatType(type) {
    const labels = { PRODUCTO: "Producto", SERVICIO: "Servicio", TRANSPORTE: "Transporte" };
    return labels[type] || "Anuncio";
}

function createLeafletRouteMap(container, points, options) {
    if (!window.L) {
        const fallback = document.createElement("div");
        fallback.className = "anuncio-mapa-fallback";
        fallback.textContent = "El mapa no está disponible sin conexión.";
        container.appendChild(fallback);
        return null;
    }

    const map = window.L.map(container, {
        scrollWheelZoom: Boolean(options && options.interactive),
        zoomControl: Boolean(options && options.interactive),
        attributionControl: true
    });

    window.L.tileLayer("https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png", {
        maxZoom: 19,
        attribution: "&copy; OpenStreetMap"
    }).addTo(map);

    if (options && options.interactive) {
        map.setView(UAM_COORDS, 15);
    } else if (points && points.length >= 2) {
        const line = window.L.polyline(points, { color: "#075928", weight: 5 }).addTo(map);
        points.forEach((point, index) => {
            window.L.circleMarker(point, {
                radius: index === 0 || index === points.length - 1 ? 6 : 4,
                color: "#ffffff",
                weight: 2,
                fillColor: "#075928",
                fillOpacity: 1
            }).addTo(map);
        });
        map.fitBounds(line.getBounds(), { padding: [14, 14], maxZoom: 16 });
    }
    return map;
}

function initApplicationPage() {
    let user;
    try {
        user = JSON.parse(sessionStorage.getItem(SESSION_STORAGE_KEY));
    } catch (e) {
        user = null;
    }
    if (!user || !user.correo) {
        window.location.replace("auth.html");
        return;
    }

    const perfilMenu = document.getElementById("perfil_menu");
    if (perfilMenu) {
        perfilMenu.innerHTML = `<strong>Hola, ${user.nombre}</strong><span>${user.correo}</span>`;
    }

    const page = document.body.dataset.page;
    const isOwnAdsPage = page === "mis-anuncios";
    const feed = document.getElementById("anuncios_feed");
    const status = document.getElementById("estado_listado");
    const dialog = document.getElementById("ventana");
    const detailDialog = document.getElementById("dialogo_detalle");
    const form = document.getElementById("form_anuncio");
    const routeSection = document.getElementById("campo_ruta");
    const routeStatus = document.getElementById("estado_ruta");
    const description = document.getElementById("desc");
    const counter = document.getElementById("contador");
    const message = document.getElementById("mensaje_formulario");
    const contactInput = document.getElementById("contacto_anuncio");

    const routePoints = [];
    let routeMap = null;
    let routeLayer = null;
    let detailMap = null;
    let editingAdId = null;
    let activeFilterType = "TODOS";
    let activeSearchText = "";

    const searchDialog = document.getElementById("dialogo_busqueda");
    const searchForm = document.getElementById("form_busqueda");
    const searchInput = document.getElementById("buscar_anuncios");
    const filterTypeSelect = document.getElementById("filtro_tipo");
    const searchButtonText = document.getElementById("texto_busqueda");

    function updateFilterChips() {
        document.querySelectorAll(".chip-filtro").forEach((chip) => {
            chip.classList.toggle("activo", chip.dataset.tipo === activeFilterType);
        });
    }

    document.querySelectorAll(".chip-filtro").forEach((chip) => {
        chip.addEventListener("click", () => {
            activeFilterType = chip.dataset.tipo;
            updateFilterChips();
            updateSearchSummary();
            renderAds();
        });
    });

    function updateSearchSummary() {
        const typeLabels = { TODOS: "Todos", PRODUCTO: "Producto", SERVICIO: "Servicio", TRANSPORTE: "Transporte" };
        const parts = [];
        if (activeSearchText) parts.push(`Buscar: ${activeSearchText}`);
        if (activeFilterType !== "TODOS") parts.push(typeLabels[activeFilterType]);
        searchButtonText.textContent = parts.length ? parts.join(" · ") : "Buscar anuncios por título o descripción";
    }

    function drawSelectedRoute() {
        if (!routeMap || !routeLayer) return;
        routeLayer.clearLayers();
        if (routePoints.length) {
            window.L.polyline(routePoints, { color: "#075928", weight: 5 }).addTo(routeLayer);
            routePoints.forEach((point, index) => {
                window.L.circleMarker(point, {
                    radius: index === 0 || index === routePoints.length - 1 ? 7 : 5,
                    color: "#ffffff",
                    weight: 2,
                    fillColor: index === 0 ? "#0a7d3b" : "#075928",
                    fillOpacity: 1
                }).addTo(routeLayer);
            });
        }
        routeStatus.textContent = routePoints.length < 2
            ? `Puntos marcados: ${routePoints.length}. Añade al menos dos.`
            : `Ruta lista: ${routePoints.length} puntos marcados.`;
    }

    function initializeRouteMap() {
        if (routeMap) {
            window.setTimeout(() => routeMap.invalidateSize(), 100);
            return;
        }
        routeMap = createLeafletRouteMap(document.getElementById("mapa_ruta"), [], { interactive: true });
        if (!routeMap) return;
        routeLayer = window.L.layerGroup().addTo(routeMap);
        routeMap.on("click", (event) => {
            routePoints.push([Number(event.latlng.lat.toFixed(6)), Number(event.latlng.lng.toFixed(6))]);
            drawSelectedRoute();
        });
        routeMap.whenReady(() => window.setTimeout(() => routeMap.invalidateSize(), 100));
        drawSelectedRoute();
    }

    function resetRoute() {
        routePoints.length = 0;
        drawSelectedRoute();
    }

    function updateTypeFields() {
        const isTransport = form.elements.tipo.value === "TRANSPORTE";
        routeSection.hidden = !isTransport;
        if (isTransport) initializeRouteMap();
    }

    function openEditAd(ad) {
        editingAdId = ad.id;
        form.reset();
        showMessage(message, "", false);

        form.elements.titulo.value = ad.titulo || "";
        form.elements.tipo.value = ad.tipo || "PRODUCTO";
        description.value = ad.descripcion || "";
        counter.textContent = `${description.value.length}/500`;
        contactInput.value = ad.contacto || user.correo;

        resetRoute();
        updateTypeFields();

        if (ad.tipo === "TRANSPORTE" && Array.isArray(ad.ruta)) {
            ad.ruta.forEach((pt) => {
                if (Array.isArray(pt) && pt.length >= 2) {
                    routePoints.push([Number(pt[0]), Number(pt[1])]);
                }
            });
            drawSelectedRoute();
        }

        dialog.showModal();
    }

    function openAdDetails(ad) {
        document.getElementById("detalle_tipo").textContent = formatType(ad.tipo);
        document.getElementById("detalle_titulo").textContent = ad.titulo;
        document.getElementById("detalle_descripcion").textContent = ad.descripcion;
        document.getElementById("detalle_autor").textContent = `Publicado por ${ad.autorNombre}`;
        document.getElementById("detalle_contacto").textContent = `Contacto: ${ad.contacto}`;

        const btnContactar = document.getElementById("btn_contactar_directo");
        if (ad.contacto.includes("@")) {
            btnContactar.href = ad.enlaceContacto || `mailto:${ad.contacto}`;
            btnContactar.textContent = "Enviar correo";
        } else {
            const soloNumeros = ad.contacto.replace(/\D/g, "");
            const prefijo = soloNumeros.length === 10 ? "57" + soloNumeros : soloNumeros;
            btnContactar.href = `https://wa.me/${prefijo}?text=${encodeURIComponent("Hola, vi tu anuncio en URequest: " + ad.titulo)}`;
            btnContactar.textContent = "Escribir por WhatsApp";
        }

        const routeDetailSection = document.getElementById("detalle_campo_ruta");
        const detailMapContainer = document.getElementById("mapa_detalle");
        routeDetailSection.hidden = ad.tipo !== "TRANSPORTE";
        detailMapContainer.replaceChildren();

        detailDialog.showModal();
        if (ad.tipo === "TRANSPORTE") {
            detailMap = createLeafletRouteMap(detailMapContainer, ad.ruta, { interactive: false });
            if (detailMap) window.setTimeout(() => detailMap.invalidateSize(), 100);
        }
    }

    async function deleteAd(idAnuncio) {
        if (!confirm("¿Deseas eliminar este anuncio? Dejará de ser visible para la comunidad.")) return;
        try {
            const resp = await fetch(`/api/anuncios?id=${idAnuncio}&correo=${encodeURIComponent(user.correo)}`, {
                method: "DELETE"
            });
            const data = await resp.json();
            if (!resp.ok) throw new Error(data.error || "No se pudo eliminar.");
            renderAds();
        } catch (error) {
            alert(error.message);
        }
    }

    function createAdCard(ad) {
        const card = document.createElement("article");
        card.className = "anuncio-card";
        card.tabIndex = 0;
        card.addEventListener("click", (event) => {
            if (event.target instanceof Element && event.target.closest("a, button")) return;
            openAdDetails(ad);
        });

        const content = document.createElement("div");
        content.className = "anuncio-card-contenido";

        const badge = document.createElement("span");
        badge.className = "anuncio-tipo";
        badge.textContent = formatType(ad.tipo);

        const title = document.createElement("h2");
        title.textContent = ad.titulo;

        const text = document.createElement("p");
        text.className = "anuncio-descripcion";
        text.textContent = ad.descripcion;

        const metadata = document.createElement("div");
        metadata.className = "anuncio-metadata";
        metadata.innerHTML = `<span>Publicado por ${ad.autorNombre}</span>`;

        const contact = document.createElement("p");
        contact.className = "anuncio-contacto";
        contact.textContent = `Contacto: ${ad.contacto}`;

        content.append(badge, title, text, metadata, contact);

        if (isOwnAdsPage && ad.autorCorreo === user.correo) {
            const btnEditar = document.createElement("button");
            btnEditar.type = "button";
            btnEditar.className = "btn-editar-anuncio";
            btnEditar.textContent = "Editar anuncio";
            btnEditar.addEventListener("click", () => openEditAd(ad));

            const btnEliminar = document.createElement("button");
            btnEliminar.type = "button";
            btnEliminar.className = "btn-eliminar-anuncio";
            btnEliminar.textContent = "Eliminar anuncio";
            btnEliminar.addEventListener("click", () => deleteAd(ad.id));

            content.append(btnEditar, btnEliminar);
        }

        card.appendChild(content);

        if (ad.tipo === "TRANSPORTE" && Array.isArray(ad.ruta) && ad.ruta.length >= 2) {
            const mapContainer = document.createElement("div");
            mapContainer.className = "anuncio-mapa";
            card.appendChild(mapContainer);
            const map = createLeafletRouteMap(mapContainer, ad.ruta, { interactive: false });
            if (map) window.setTimeout(() => map.invalidateSize(), 0);
        }
        return card;
    }

    async function renderAds() {
        feed.replaceChildren();
        showMessage(status, "Cargando anuncios...", false);
        try {
            const response = await fetch("/api/anuncios");
            const ads = await response.json();
            if (!response.ok) throw new Error(ads.error || "Error al cargar anuncios.");

            const searchTerm = normalizeText(activeSearchText);
            const visibleAds = ads.filter((ad) => {
                if (isOwnAdsPage && ad.autorCorreo !== user.correo) return false;
                if (activeFilterType !== "TODOS" && ad.tipo !== activeFilterType) return false;
                const searchContent = normalizeText(`${ad.titulo} ${ad.descripcion}`);
                return !searchTerm || searchContent.includes(searchTerm);
            });

            showMessage(status, `${visibleAds.length} anuncio${visibleAds.length === 1 ? "" : "s"}`, false);
            if (!visibleAds.length) {
                const empty = document.createElement("p");
                empty.className = "vacio-anuncios";
                empty.textContent = isOwnAdsPage
                    ? "Todavía no has publicado anuncios. Usa «Crear anuncio» para compartir el primero."
                    : "No hay anuncios que coincidan con tu búsqueda.";
                feed.appendChild(empty);
                return;
            }
            visibleAds.forEach((ad) => feed.appendChild(createAdCard(ad)));
        } catch (error) {
            showMessage(status, error.message, true);
        }
    }

    // Eventos del menú lateral y modales
    const menu = document.getElementById("menu_desplegable");
    const shade = document.getElementById("capa_superior");
    const closeMenu = () => {
        menu.style.right = "-500px";
        shade.classList.remove("activa");
    };
    document.getElementById("boton_menu_desplegable").addEventListener("click", () => {
        menu.style.right = "0px";
        shade.classList.add("activa");
    });
    document.getElementById("btn_cierre_menu_desplegable").addEventListener("click", closeMenu);
    shade.addEventListener("click", closeMenu);

    document.getElementById("btn_cerrar_sesion").addEventListener("click", () => {
        sessionStorage.removeItem(SESSION_STORAGE_KEY);
        window.location.replace("auth.html");
    });

    document.getElementById("btn_crear_anuncio").addEventListener("click", () => {
        editingAdId = null;
        closeMenu();
        form.reset();
        contactInput.value = user.correo;
        counter.textContent = "0/500";
        showMessage(message, "", false);
        resetRoute();
        updateTypeFields();
        dialog.showModal();
    });

    document.getElementById("cerrar").addEventListener("click", () => dialog.close());
    document.getElementById("cerrar_detalle").addEventListener("click", () => detailDialog.close());
    detailDialog.addEventListener("close", () => {
        if (detailMap) { detailMap.remove(); detailMap = null; }
    });

    form.elements.tipo.forEach((radio) => radio.addEventListener("change", updateTypeFields));
    description.addEventListener("input", () => { counter.textContent = `${description.value.length}/500`; });
    document.getElementById("deshacer_ruta").addEventListener("click", () => { routePoints.pop(); drawSelectedRoute(); });
    document.getElementById("limpiar_ruta").addEventListener("click", resetRoute);

    document.getElementById("abrir_busqueda").addEventListener("click", () => {
        searchInput.value = activeSearchText;
        filterTypeSelect.value = activeFilterType;
        searchDialog.showModal();
    });
    document.getElementById("cancelar_busqueda").addEventListener("click", () => searchDialog.close());
    document.getElementById("limpiar_busqueda").addEventListener("click", () => {
        searchInput.value = "";
        filterTypeSelect.value = "TODOS";
    });
    searchForm.addEventListener("submit", (event) => {
        event.preventDefault();
        activeSearchText = searchInput.value.trim();
        activeFilterType = filterTypeSelect.value;
        updateFilterChips();
        updateSearchSummary();
        renderAds();
        searchDialog.close();
    });

    form.addEventListener("submit", async (event) => {
        event.preventDefault();
        const formData = new FormData(form);
        const tipo = String(formData.get("tipo") || "");
        if (tipo === "TRANSPORTE" && routePoints.length < 2) {
            showMessage(message, "Marca al menos dos puntos en el mapa para guardar la ruta.", true);
            return;
        }

        const isEditing = editingAdId !== null;
        const payload = {
            ...(isEditing ? { id: editingAdId } : {}),
            titulo: String(formData.get("titulo") || "").trim(),
            tipo,
            descripcion: String(formData.get("descripcion") || "").trim(),
            contacto: String(formData.get("contacto") || "").trim(),
            autorCorreo: user.correo,
            ruta: tipo === "TRANSPORTE" ? routePoints.slice() : []
        };

        try {
            const response = await fetch("/api/anuncios", {
                method: isEditing ? "PUT" : "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify(payload)
            });
            const data = await response.json();
            if (!response.ok) throw new Error(data.error || "No se pudo guardar el anuncio.");

            editingAdId = null;
            dialog.close();
            renderAds();
        } catch (error) {
            showMessage(message, error.message, true);
        }
    });

    updateSearchSummary();
    renderAds();
}

if (document.body.dataset.page === "auth") {
    initAuthenticationPage();
} else {
    initApplicationPage();
}