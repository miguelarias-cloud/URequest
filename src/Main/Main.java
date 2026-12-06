package Main;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import dao.AnuncioDAO;
import dao.AnuncioDAOMySQL;
import dao.UsuarioDAO;
import dao.UsuarioDAOMySQL;
import modelo.Anuncio;
import modelo.PuntoRuta;
import modelo.TipoAnuncio;
import modelo.Usuario;
import servicio.AnuncioService;
import servicio.AuthService;

import java.io.File;
import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class Main {

    private static final String CARPETA_WEB = ".";

    public static void main(String[] args) throws IOException {
        UsuarioDAO usuarioDAO = new UsuarioDAOMySQL();
        AnuncioDAO anuncioDAO = new AnuncioDAOMySQL();

        AuthService authService = new AuthService(usuarioDAO);
        AnuncioService anuncioService = new AnuncioService(anuncioDAO);

        HttpServer server = HttpServer.create(new InetSocketAddress(8080), 0);

        // Registro de usuario
        server.createContext("/api/registro", exchange -> {
            if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
                enviarJson(exchange, 405, "{\"error\":\"Método no permitido\"}");
                return;
            }
            try {
                String body = leerCuerpo(exchange);
                String nombre = extraerCampo(body, "nombre");
                String correo = extraerCampo(body, "correo");
                String password = extraerCampo(body, "password");
                String telefono = extraerCampo(body, "telefono");
                String carrera = extraerCampo(body, "carrera");

                Usuario u = authService.registrar(nombre, correo, password, telefono, carrera);
                String resp = String.format("{\"id\":%d,\"nombre\":\"%s\",\"correo\":\"%s\"}",
                        u.getId(), escaparJson(u.getNombre()), escaparJson(u.getCorreoInstitucional()));
                enviarJson(exchange, 201, resp);
            } catch (Exception e) {
                e.printStackTrace();
                enviarJson(exchange, 400, "{\"error\":\"" + escaparJson(e.getMessage()) + "\"}");
            }
        });

        // Inicio de sesión
        server.createContext("/api/login", exchange -> {
            if (!"POST".equalsIgnoreCase(exchange.getRequestMethod())) {
                enviarJson(exchange, 405, "{\"error\":\"Método no permitido\"}");
                return;
            }
            try {
                String body = leerCuerpo(exchange);
                String correo = extraerCampo(body, "correo");
                String password = extraerCampo(body, "password");

                Optional<Usuario> userOpt = authService.iniciarSesion(correo, password);
                if (userOpt.isPresent()) {
                    Usuario u = userOpt.get();
                    String resp = String.format("{\"id\":%d,\"nombre\":\"%s\",\"correo\":\"%s\"}",
                            u.getId(), escaparJson(u.getNombre()), escaparJson(u.getCorreoInstitucional()));
                    enviarJson(exchange, 200, resp);
                } else {
                    enviarJson(exchange, 401, "{\"error\":\"Correo o contraseña incorrectos.\"}");
                }
            } catch (Exception e) {
                e.printStackTrace();
                enviarJson(exchange, 400, "{\"error\":\"" + escaparJson(e.getMessage()) + "\"}");
            }
        });

        // Listar, Crear, Editar y Eliminar Anuncios
        server.createContext("/api/anuncios", exchange -> {
            String method = exchange.getRequestMethod();
            try {
                if ("GET".equalsIgnoreCase(method)) {
                    List<Anuncio> lista = anuncioService.obtenerTodosLosAnuncios();
                    enviarJson(exchange, 200, serializarAnuncios(lista));
                } else if ("POST".equalsIgnoreCase(method)) {
                    String body = leerCuerpo(exchange);
                    String correoAutor = extraerCampo(body, "autorCorreo");
                    Usuario autor = usuarioDAO.buscarPorCorreo(correoAutor)
                            .orElseThrow(() -> new IllegalArgumentException("Usuario no encontrado."));

                    String titulo = extraerCampo(body, "titulo");
                    TipoAnuncio tipo = TipoAnuncio.valueOf(extraerCampo(body, "tipo"));
                    String descripcion = extraerCampo(body, "descripcion");
                    String contacto = extraerCampo(body, "contacto");
                    List<PuntoRuta> ruta = extraerRuta(body);

                    Anuncio creado = anuncioService.publicarAnuncio(titulo, tipo, descripcion, contacto, ruta, autor);
                    enviarJson(exchange, 201, "{\"id\":" + creado.getId() + ",\"mensaje\":\"Anuncio publicado\"}");
                } else if ("PUT".equalsIgnoreCase(method)) {
                    String body = leerCuerpo(exchange);
                    String idStr = extraerCampo(body, "id");
                    if (idStr.isBlank()) {
                        idStr = extraerNumero(body, "id");
                    }
                    int idAnuncio = Integer.parseInt(idStr);

                    String correoAutor = extraerCampo(body, "autorCorreo");
                    Usuario solicitante = usuarioDAO.buscarPorCorreo(correoAutor)
                            .orElseThrow(() -> new SecurityException("Usuario no autorizado."));

                    String titulo = extraerCampo(body, "titulo");
                    TipoAnuncio tipo = TipoAnuncio.valueOf(extraerCampo(body, "tipo"));
                    String descripcion = extraerCampo(body, "descripcion");
                    String contacto = extraerCampo(body, "contacto");
                    List<PuntoRuta> ruta = extraerRuta(body);

                    Anuncio editado = anuncioService.editarAnuncio(
                            idAnuncio, titulo, tipo, descripcion, contacto, ruta, solicitante);
                    enviarJson(exchange, 200, "{\"id\":" + editado.getId() + ",\"mensaje\":\"Anuncio actualizado\"}");
                } else if ("DELETE".equalsIgnoreCase(method)) {
                    String query = exchange.getRequestURI().getQuery();
                    int idAnuncio = Integer.parseInt(obtenerParamQuery(query, "id"));
                    String correo = obtenerParamQuery(query, "correo");
                    Usuario solicitante = usuarioDAO.buscarPorCorreo(correo)
                            .orElseThrow(() -> new SecurityException("Usuario no autorizado."));

                    anuncioService.cerrarAnuncio(idAnuncio, solicitante);
                    enviarJson(exchange, 200, "{\"mensaje\":\"Anuncio eliminado\"}");
                } else {
                    enviarJson(exchange, 405, "{\"error\":\"Método no permitido\"}");
                }
            } catch (Exception e) {
                e.printStackTrace();
                enviarJson(exchange, 400, "{\"error\":\"" + escaparJson(e.getMessage()) + "\"}");
            }
        });

        // Servir archivos estáticos
        server.createContext("/", exchange -> {
            String path = exchange.getRequestURI().getPath();
            if ("/".equals(path)) path = "/auth.html";
            File archivo = new File(CARPETA_WEB + path).getCanonicalFile();
            File raiz = new File(CARPETA_WEB).getCanonicalFile();

            if (!archivo.getPath().startsWith(raiz.getPath()) || !archivo.exists() || archivo.isDirectory()) {
                byte[] msg = "404 No encontrado".getBytes(StandardCharsets.UTF_8);
                exchange.sendResponseHeaders(404, msg.length);
                exchange.getResponseBody().write(msg);
                exchange.close();
                return;
            }

            String mime = detectarMime(archivo.getName());
            byte[] bytes = Files.readAllBytes(archivo.toPath());
            exchange.getResponseHeaders().set("Content-Type", mime);
            exchange.sendResponseHeaders(200, bytes.length);
            exchange.getResponseBody().write(bytes);
            exchange.close();
        });

        server.setExecutor(null);
        server.start();
        System.out.println("Servidor URequest activo en: http://localhost:8080/auth.html");
    }

    // --- Utilidades JSON y HTTP
    private static String leerCuerpo(HttpExchange ex) throws IOException {
        return new String(ex.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
    }

    private static void enviarJson(HttpExchange ex, int status, String json) throws IOException {
        byte[] bytes = json.getBytes(StandardCharsets.UTF_8);
        ex.getResponseHeaders().set("Content-Type", "application/json; charset=UTF-8");
        ex.sendResponseHeaders(status, bytes.length);
        try (OutputStream os = ex.getResponseBody()) {
            os.write(bytes);
        }
    }

    private static String extraerCampo(String json, String clave) {
        Pattern p = Pattern.compile("\"" + clave + "\"\\s*:\\s*\"((?:[^\"\\\\]|\\\\.)*)\"");
        Matcher m = p.matcher(json);
        return m.find() ? m.group(1).replace("\\n", "\n").replace("\\\"", "\"") : "";
    }

    private static String extraerNumero(String json, String clave) {
        Pattern p = Pattern.compile("\"" + clave + "\"\\s*:\\s*(-?\\d+)");
        Matcher m = p.matcher(json);
        return m.find() ? m.group(1) : "";
    }

    private static List<PuntoRuta> extraerRuta(String json) {
        List<PuntoRuta> puntos = new ArrayList<>();
        int idxRuta = json.indexOf("\"ruta\"");
        if (idxRuta == -1) return puntos;

        int inicio = json.indexOf('[', idxRuta);
        if (inicio == -1) return puntos;

        int nivel = 0;
        int fin = -1;
        for (int i = inicio; i < json.length(); i++) {
            char c = json.charAt(i);
            if (c == '[') nivel++;
            else if (c == ']') {
                nivel--;
                if (nivel == 0) {
                    fin = i;
                    break;
                }
            }
        }

        if (fin > inicio) {
            String contenidoRuta = json.substring(inicio + 1, fin);
            Pattern pPar = Pattern.compile("\\[\\s*(-?\\d+(?:\\.\\d+)?)\\s*,\\s*(-?\\d+(?:\\.\\d+)?)\\s*\\]");
            Matcher mPar = pPar.matcher(contenidoRuta);
            while (mPar.find()) {
                puntos.add(new PuntoRuta(Double.parseDouble(mPar.group(1)), Double.parseDouble(mPar.group(2))));
            }
        }
        return puntos;
    }

    private static String serializarAnuncios(List<Anuncio> lista) {
        StringBuilder sb = new StringBuilder("[");
        for (int i = 0; i < lista.size(); i++) {
            Anuncio a = lista.get(i);
            if (i > 0) sb.append(",");
            sb.append("{")
              .append("\"id\":").append(a.getId()).append(",")
              .append("\"titulo\":\"").append(escaparJson(a.getTitulo())).append("\",")
              .append("\"descripcion\":\"").append(escaparJson(a.getDescripcion())).append("\",")
              .append("\"tipo\":\"").append(a.getTipo().name()).append("\",")
              .append("\"contacto\":\"").append(escaparJson(a.getContacto())).append("\",")
              .append("\"enlaceContacto\":\"").append(escaparJson(a.generarEnlaceContactoDirecto())).append("\",")
              .append("\"autorCorreo\":\"").append(escaparJson(a.getAutor().getCorreoInstitucional())).append("\",")
              .append("\"autorNombre\":\"").append(escaparJson(a.getAutor().getNombre())).append("\",")
              .append("\"fechaPublicacion\":\"").append(a.getFechaPublicacion().toString()).append("\",")
              .append("\"ruta\":[");
            List<PuntoRuta> r = a.getRuta();
            for (int j = 0; j < r.size(); j++) {
                if (j > 0) sb.append(",");
                sb.append("[").append(r.get(j).getLatitud()).append(",").append(r.get(j).getLongitud()).append("]");
            }
            sb.append("]}");
        }
        sb.append("]");
        return sb.toString();
    }

    private static String escaparJson(String texto) {
        if (texto == null) return "";
        return texto.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n").replace("\r", "");
    }

    private static String obtenerParamQuery(String query, String clave) {
        if (query == null) return "";
        for (String par : query.split("&")) {
            String[] kv = par.split("=", 2);
            if (kv.length == 2 && kv[0].equals(clave)) return kv[1];
        }
        return "";
    }

    private static String detectarMime(String nombre) {
        if (nombre.endsWith(".html")) return "text/html; charset=UTF-8";
        if (nombre.endsWith(".css")) return "text/css; charset=UTF-8";
        if (nombre.endsWith(".js")) return "application/javascript; charset=UTF-8";
        if (nombre.endsWith(".png")) return "image/png";
        if (nombre.endsWith(".jpg") || nombre.endsWith(".jpeg")) return "image/jpeg";
        return "application/octet-stream";
    }
}