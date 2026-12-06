package dao;

import conexion.ConexionBD;
import modelo.Anuncio;
import modelo.PuntoRuta;
import modelo.TipoAnuncio;
import modelo.Usuario;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

public class AnuncioDAOMySQL implements AnuncioDAO {

    @Override
    public Anuncio guardar(Anuncio anuncio) {
        String sqlAnuncio = "INSERT INTO anuncios (id_autor, titulo, descripcion, tipo, contacto, activo) VALUES (?, ?, ?, ?, ?, 1)";
        String sqlRuta = "INSERT INTO puntos_ruta (id_anuncio, orden, latitud, longitud) VALUES (?, ?, ?, ?)";

        try (Connection conn = ConexionBD.obtenerConexion()) {
            conn.setAutoCommit(false);
            try (PreparedStatement stmt = conn.prepareStatement(sqlAnuncio, Statement.RETURN_GENERATED_KEYS)) {
                stmt.setInt(1, anuncio.getAutor().getId());
                stmt.setString(2, anuncio.getTitulo());
                stmt.setString(3, anuncio.getDescripcion());
                stmt.setString(4, anuncio.getTipo().name());
                stmt.setString(5, anuncio.getContacto());
                stmt.executeUpdate();

                try (ResultSet keys = stmt.getGeneratedKeys()) {
                    if (keys.next()) {
                        anuncio.setId(keys.getInt(1));
                    }
                }

                if (!anuncio.getRuta().isEmpty()) {
                    try (PreparedStatement stmtRuta = conn.prepareStatement(sqlRuta)) {
                        int orden = 1;
                        for (PuntoRuta punto : anuncio.getRuta()) {
                            stmtRuta.setInt(1, anuncio.getId());
                            stmtRuta.setInt(2, orden++);
                            stmtRuta.setDouble(3, punto.getLatitud());
                            stmtRuta.setDouble(4, punto.getLongitud());
                            stmtRuta.addBatch();
                        }
                        stmtRuta.executeBatch();
                    }
                }
                conn.commit();
                return anuncio;
            } catch (SQLException e) {
                conn.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new RuntimeException("Error al guardar anuncio en MySQL: " + e.getMessage(), e);
        }
    }

    @Override
    public boolean actualizar(Anuncio anuncio) {
        String sqlAnuncio = "UPDATE anuncios SET titulo = ?, descripcion = ?, tipo = ?, contacto = ? " +
                          "WHERE id_anuncio = ? AND activo = 1";
        String sqlBorrarRuta = "DELETE FROM puntos_ruta WHERE id_anuncio = ?";
        String sqlInsertRuta = "INSERT INTO puntos_ruta (id_anuncio, orden, latitud, longitud) VALUES (?, ?, ?, ?)";

        try (Connection conn = ConexionBD.obtenerConexion()) {
            conn.setAutoCommit(false);
            try {
                int filasAfectadas;
                try (PreparedStatement stmt = conn.prepareStatement(sqlAnuncio)) {
                    stmt.setString(1, anuncio.getTitulo());
                    stmt.setString(2, anuncio.getDescripcion());
                    stmt.setString(3, anuncio.getTipo().name());
                    stmt.setString(4, anuncio.getContacto());
                    stmt.setInt(5, anuncio.getId());
                    filasAfectadas = stmt.executeUpdate();
                }

                if (filasAfectadas == 0) {
                    conn.rollback();
                    return false;
                }

                try (PreparedStatement stmtBorrar = conn.prepareStatement(sqlBorrarRuta)) {
                    stmtBorrar.setInt(1, anuncio.getId());
                    stmtBorrar.executeUpdate();
                }

                if (!anuncio.getRuta().isEmpty()) {
                    try (PreparedStatement stmtRuta = conn.prepareStatement(sqlInsertRuta)) {
                        int orden = 1;
                        for (PuntoRuta punto : anuncio.getRuta()) {
                            stmtRuta.setInt(1, anuncio.getId());
                            stmtRuta.setInt(2, orden++);
                            stmtRuta.setDouble(3, punto.getLatitud());
                            stmtRuta.setDouble(4, punto.getLongitud());
                            stmtRuta.addBatch();
                        }
                        stmtRuta.executeBatch();
                    }
                }

                conn.commit();
                return true;
            } catch (SQLException e) {
                conn.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new RuntimeException("Error al actualizar anuncio en MySQL: " + e.getMessage(), e);
        }
    }

    @Override
    public List<Anuncio> listarActivos() {
        String sql = "SELECT a.*, u.nombre, u.correo_institucional, u.telefono, u.carrera " +
                     "FROM anuncios a JOIN usuarios u ON a.id_autor = u.id_usuario " +
                     "WHERE a.activo = 1 ORDER BY a.fecha_publicacion DESC";
        return ejecutarConsultaAnuncios(sql, null);
    }

    @Override
    public List<Anuncio> buscarPorTipo(TipoAnuncio tipo) {
        String sql = "SELECT a.*, u.nombre, u.correo_institucional, u.telefono, u.carrera " +
                     "FROM anuncios a JOIN usuarios u ON a.id_autor = u.id_usuario " +
                     "WHERE a.activo = 1 AND a.tipo = ? ORDER BY a.fecha_publicacion DESC";
        return ejecutarConsultaAnuncios(sql, tipo.name());
    }

    @Override
    public Optional<Anuncio> buscarPorId(int id) {
        String sql = "SELECT a.*, u.nombre, u.correo_institucional, u.telefono, u.carrera " +
                     "FROM anuncios a JOIN usuarios u ON a.id_autor = u.id_usuario " +
                     "WHERE a.id_anuncio = ?";
        try (Connection conn = ConexionBD.obtenerConexion();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, id);
            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) {
                    return Optional.of(mapearAnuncio(conn, rs));
                }
            }
            return Optional.empty();
        } catch (SQLException e) {
            throw new RuntimeException("Error al buscar anuncio por ID: " + e.getMessage(), e);
        }
    }

    @Override
    public boolean eliminar(int id) {
        String sql = "UPDATE anuncios SET activo = 0 WHERE id_anuncio = ?";
        try (Connection conn = ConexionBD.obtenerConexion();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, id);
            return stmt.executeUpdate() > 0;
        } catch (SQLException e) {
            throw new RuntimeException("Error al eliminar anuncio: " + e.getMessage(), e);
        }
    }

    private List<Anuncio> ejecutarConsultaAnuncios(String sql, String parametro) {
        List<Anuncio> lista = new ArrayList<>();
        try (Connection conn = ConexionBD.obtenerConexion();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            if (parametro != null) {
                stmt.setString(1, parametro);
            }
            try (ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    lista.add(mapearAnuncio(conn, rs));
                }
            }
            return lista;
        } catch (SQLException e) {
            throw new RuntimeException("Error al listar anuncios: " + e.getMessage(), e);
        }
    }

    private Anuncio mapearAnuncio(Connection conn, ResultSet rs) throws SQLException {
        int idAnuncio = rs.getInt("id_anuncio");
        Usuario autor = new Usuario(
            rs.getInt("id_autor"),
            rs.getString("nombre"),
            rs.getString("correo_institucional"),
            "", "",
            rs.getString("telefono"),
            rs.getString("carrera")
        );

        List<PuntoRuta> ruta = new ArrayList<>();
        String sqlPuntos = "SELECT latitud, longitud FROM puntos_ruta WHERE id_anuncio = ? ORDER BY orden ASC";
        try (PreparedStatement stmtPuntos = conn.prepareStatement(sqlPuntos)) {
            stmtPuntos.setInt(1, idAnuncio);
            try (ResultSet rsPuntos = stmtPuntos.executeQuery()) {
                while (rsPuntos.next()) {
                    ruta.add(new PuntoRuta(rsPuntos.getDouble("latitud"), rsPuntos.getDouble("longitud")));
                }
            }
        }

        return new Anuncio(
            idAnuncio,
            rs.getString("titulo"),
            rs.getString("descripcion"),
            TipoAnuncio.valueOf(rs.getString("tipo")),
            rs.getString("contacto"),
            autor,
            ruta
        );
    }
}