-- MySQL dump 10.13  Distrib 8.0.19, for Win64 (x86_64)
--
-- Host: localhost    Database: urequest
-- ------------------------------------------------------
-- Server version	26.7.0

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;
SET @MYSQLDUMP_TEMP_LOG_BIN = @@SESSION.SQL_LOG_BIN;
SET @@SESSION.SQL_LOG_BIN= 0;

--
-- GTID state at the beginning of the backup 
--

SET @@GLOBAL.GTID_PURGED=/*!80000 '+'*/ 'ad24f956-ab29-11f1-8fbb-acf466587f7d:1-180';

--
-- Table structure for table `avisos_campus`
--

DROP TABLE IF EXISTS `avisos_campus`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `avisos_campus` (
  `id_aviso` int NOT NULL AUTO_INCREMENT,
  `titulo_entidad` varchar(100) NOT NULL,
  `mensaje` varchar(255) NOT NULL,
  `ubicacion_evento` varchar(120) DEFAULT NULL,
  `activo` tinyint(1) DEFAULT '1',
  `fecha_publicacion` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_aviso`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `avisos_campus`
--

LOCK TABLES `avisos_campus` WRITE;
/*!40000 ALTER TABLE `avisos_campus` DISABLE KEYS */;
/*!40000 ALTER TABLE `avisos_campus` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `categorias`
--

DROP TABLE IF EXISTS `categorias`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `categorias` (
  `id_categoria` int NOT NULL AUTO_INCREMENT,
  `nombre` varchar(80) NOT NULL,
  `icono_material` varchar(50) NOT NULL,
  `descripcion` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`id_categoria`),
  UNIQUE KEY `nombre` (`nombre`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `categorias`
--

LOCK TABLES `categorias` WRITE;
/*!40000 ALTER TABLE `categorias` DISABLE KEYS */;
INSERT INTO `categorias` VALUES (1,'Textbooks & Course Materials','menu_book','Libros de texto y guías'),(2,'Housing & Sublets','home','Subarriendos y compañeros de cuarto'),(3,'Study Groups','groups','Grupos de estudio'),(4,'Tutoring & Skills','school','Tutorías académicas'),(5,'Rideshare','directions_car','Transporte compartido'),(6,'Lost & Found','troubleshoot','Objetos perdidos y encontrados');
/*!40000 ALTER TABLE `categorias` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `conversaciones`
--

DROP TABLE IF EXISTS `conversaciones`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `conversaciones` (
  `id_conversacion` int NOT NULL AUTO_INCREMENT,
  `id_publicacion` int NOT NULL,
  `id_interesado` int NOT NULL,
  `canal_preferido` enum('chat_app','correo','sms_relay') NOT NULL DEFAULT 'chat_app',
  `estado_acuerdo` enum('en_discusion','agendado','completado') NOT NULL DEFAULT 'en_discusion',
  `fecha_ultimo_mensaje` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_conversacion`),
  UNIQUE KEY `uk_pub_interesado` (`id_publicacion`,`id_interesado`),
  KEY `fk_conv_interesado` (`id_interesado`),
  CONSTRAINT `fk_conv_interesado` FOREIGN KEY (`id_interesado`) REFERENCES `usuarios` (`id_usuario`) ON DELETE CASCADE,
  CONSTRAINT `fk_conv_publicacion` FOREIGN KEY (`id_publicacion`) REFERENCES `publicaciones` (`id_publicacion`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `conversaciones`
--

LOCK TABLES `conversaciones` WRITE;
/*!40000 ALTER TABLE `conversaciones` DISABLE KEYS */;
/*!40000 ALTER TABLE `conversaciones` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `etiquetas_publicacion`
--

DROP TABLE IF EXISTS `etiquetas_publicacion`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `etiquetas_publicacion` (
  `id_tag` int NOT NULL AUTO_INCREMENT,
  `id_publicacion` int NOT NULL,
  `nombre_tag` varchar(50) NOT NULL,
  PRIMARY KEY (`id_tag`),
  KEY `fk_tag_publicacion` (`id_publicacion`),
  CONSTRAINT `fk_tag_publicacion` FOREIGN KEY (`id_publicacion`) REFERENCES `publicaciones` (`id_publicacion`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `etiquetas_publicacion`
--

LOCK TABLES `etiquetas_publicacion` WRITE;
/*!40000 ALTER TABLE `etiquetas_publicacion` DISABLE KEYS */;
/*!40000 ALTER TABLE `etiquetas_publicacion` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `imagenes_publicacion`
--

DROP TABLE IF EXISTS `imagenes_publicacion`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `imagenes_publicacion` (
  `id_imagen` int NOT NULL AUTO_INCREMENT,
  `id_publicacion` int NOT NULL,
  `url_imagen` varchar(255) NOT NULL,
  `etiqueta_descripcion` varchar(100) DEFAULT NULL,
  `orden` tinyint unsigned NOT NULL DEFAULT '1',
  PRIMARY KEY (`id_imagen`),
  KEY `fk_img_publicacion` (`id_publicacion`),
  CONSTRAINT `fk_img_publicacion` FOREIGN KEY (`id_publicacion`) REFERENCES `publicaciones` (`id_publicacion`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `imagenes_publicacion`
--

LOCK TABLES `imagenes_publicacion` WRITE;
/*!40000 ALTER TABLE `imagenes_publicacion` DISABLE KEYS */;
/*!40000 ALTER TABLE `imagenes_publicacion` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `mensajes`
--

DROP TABLE IF EXISTS `mensajes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `mensajes` (
  `id_mensaje` int NOT NULL AUTO_INCREMENT,
  `id_conversacion` int NOT NULL,
  `id_remitente` int NOT NULL,
  `contenido_texto` text NOT NULL,
  `adjunto_url` varchar(255) DEFAULT NULL,
  `es_invitacion_cita` tinyint(1) DEFAULT '0',
  `fecha_hora_cita` datetime DEFAULT NULL,
  `lugar_cita` varchar(150) DEFAULT NULL,
  `estado_cita` enum('pendiente','aceptada','rechazada') DEFAULT NULL,
  `leido` tinyint(1) DEFAULT '0',
  `fecha_envio` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_mensaje`),
  KEY `fk_msg_conversacion` (`id_conversacion`),
  KEY `fk_msg_remitente` (`id_remitente`),
  CONSTRAINT `fk_msg_conversacion` FOREIGN KEY (`id_conversacion`) REFERENCES `conversaciones` (`id_conversacion`) ON DELETE CASCADE,
  CONSTRAINT `fk_msg_remitente` FOREIGN KEY (`id_remitente`) REFERENCES `usuarios` (`id_usuario`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mensajes`
--

LOCK TABLES `mensajes` WRITE;
/*!40000 ALTER TABLE `mensajes` DISABLE KEYS */;
/*!40000 ALTER TABLE `mensajes` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `publicaciones`
--

DROP TABLE IF EXISTS `publicaciones`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `publicaciones` (
  `id_publicacion` int NOT NULL AUTO_INCREMENT,
  `id_autor` int NOT NULL,
  `id_categoria` int NOT NULL,
  `id_zona` int NOT NULL,
  `tipo_intencion` enum('necesito','ofrezco') NOT NULL,
  `titulo` varchar(100) NOT NULL,
  `descripcion` text NOT NULL,
  `nivel_urgencia` enum('flexible','moderado','urgente') NOT NULL DEFAULT 'moderado',
  `modelo_precio` enum('gratis','intercambio','precio_fijo') NOT NULL DEFAULT 'gratis',
  `monto_precio` decimal(10,2) DEFAULT NULL,
  `unidad_precio` varchar(30) DEFAULT NULL,
  `duracion_dias` int NOT NULL DEFAULT '14',
  `permitir_chat_app` tinyint(1) DEFAULT '1',
  `mostrar_correo_publico` tinyint(1) DEFAULT '0',
  `alertas_tiempo_real` tinyint(1) DEFAULT '1',
  `vistas_totales` int DEFAULT '0',
  `estado` enum('activo','reservado','completado','borrador','archivado') NOT NULL DEFAULT 'activo',
  `fecha_creacion` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `fecha_expiracion` datetime NOT NULL,
  PRIMARY KEY (`id_publicacion`),
  KEY `fk_pub_autor` (`id_autor`),
  KEY `fk_pub_categoria` (`id_categoria`),
  KEY `fk_pub_zona` (`id_zona`),
  CONSTRAINT `fk_pub_autor` FOREIGN KEY (`id_autor`) REFERENCES `usuarios` (`id_usuario`) ON DELETE CASCADE,
  CONSTRAINT `fk_pub_categoria` FOREIGN KEY (`id_categoria`) REFERENCES `categorias` (`id_categoria`) ON DELETE RESTRICT,
  CONSTRAINT `fk_pub_zona` FOREIGN KEY (`id_zona`) REFERENCES `zonas_campus` (`id_zona`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `publicaciones`
--

LOCK TABLES `publicaciones` WRITE;
/*!40000 ALTER TABLE `publicaciones` DISABLE KEYS */;
INSERT INTO `publicaciones` VALUES (1,2,2,1,'ofrezco','Spring Semester Sublet (Jan–May)','Habitación amoblada cerca al campus con servicios incluidos.','urgente','precio_fijo',720.00,'/month',30,1,0,1,0,'activo','2026-11-25 18:11:57','2026-12-25 13:11:57'),(2,1,1,2,'necesito','Seeking BIOL 201 Lab Notebook','Busco cuaderno de laboratorio en buen estado para este semestre.','moderado','intercambio',NULL,NULL,14,1,0,1,0,'activo','2026-11-25 18:11:57','2026-12-09 13:11:57'),(3,2,2,1,'ofrezco','Spring Semester Sublet (Jan–May)','Habitación amoblada cerca al campus con servicios incluidos.','urgente','precio_fijo',720.00,'/month',30,1,0,1,0,'activo','2026-11-25 18:12:26','2026-12-25 13:12:26'),(4,1,1,2,'necesito','Seeking BIOL 201 Lab Notebook','Busco cuaderno de laboratorio en buen estado para este semestre.','moderado','intercambio',NULL,NULL,14,1,0,1,0,'activo','2026-11-25 18:12:26','2026-12-09 13:12:26');
/*!40000 ALTER TABLE `publicaciones` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `publicaciones_guardadas`
--

DROP TABLE IF EXISTS `publicaciones_guardadas`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `publicaciones_guardadas` (
  `id_guardado` int NOT NULL AUTO_INCREMENT,
  `id_usuario` int NOT NULL,
  `id_publicacion` int NOT NULL,
  `fecha_guardado` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_guardado`),
  UNIQUE KEY `uk_usuario_publicacion` (`id_usuario`,`id_publicacion`),
  KEY `fk_guardado_publicacion` (`id_publicacion`),
  CONSTRAINT `fk_guardado_publicacion` FOREIGN KEY (`id_publicacion`) REFERENCES `publicaciones` (`id_publicacion`) ON DELETE CASCADE,
  CONSTRAINT `fk_guardado_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuarios` (`id_usuario`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `publicaciones_guardadas`
--

LOCK TABLES `publicaciones_guardadas` WRITE;
/*!40000 ALTER TABLE `publicaciones_guardadas` DISABLE KEYS */;
/*!40000 ALTER TABLE `publicaciones_guardadas` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `reportes_y_resenas`
--

DROP TABLE IF EXISTS `reportes_y_resenas`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `reportes_y_resenas` (
  `id_registro` int NOT NULL AUTO_INCREMENT,
  `id_emisor` int NOT NULL,
  `id_receptor` int NOT NULL,
  `id_publicacion` int DEFAULT NULL,
  `tipo` enum('resena','reporte') NOT NULL,
  `puntuacion` tinyint unsigned DEFAULT NULL,
  `comentario_motivo` text NOT NULL,
  `estado_revision` enum('publicado','pendiente_admin','resuelto') NOT NULL DEFAULT 'publicado',
  `fecha` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_registro`),
  KEY `fk_rep_emisor` (`id_emisor`),
  KEY `fk_rep_receptor` (`id_receptor`),
  KEY `fk_rep_publicacion` (`id_publicacion`),
  CONSTRAINT `fk_rep_emisor` FOREIGN KEY (`id_emisor`) REFERENCES `usuarios` (`id_usuario`) ON DELETE CASCADE,
  CONSTRAINT `fk_rep_publicacion` FOREIGN KEY (`id_publicacion`) REFERENCES `publicaciones` (`id_publicacion`) ON DELETE SET NULL,
  CONSTRAINT `fk_rep_receptor` FOREIGN KEY (`id_receptor`) REFERENCES `usuarios` (`id_usuario`) ON DELETE CASCADE,
  CONSTRAINT `chk_puntuacion` CHECK (((`puntuacion` is null) or ((`puntuacion` >= 1) and (`puntuacion` <= 5))))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `reportes_y_resenas`
--

LOCK TABLES `reportes_y_resenas` WRITE;
/*!40000 ALTER TABLE `reportes_y_resenas` DISABLE KEYS */;
/*!40000 ALTER TABLE `reportes_y_resenas` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `usuarios`
--

DROP TABLE IF EXISTS `usuarios`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `usuarios` (
  `id_usuario` int NOT NULL AUTO_INCREMENT,
  `nombre_completo` varchar(120) NOT NULL,
  `username` varchar(50) NOT NULL,
  `correo_institucional` varchar(120) NOT NULL,
  `contrasena_hash` varchar(255) NOT NULL,
  `rol` enum('Estudiante','Docente','Staff') NOT NULL DEFAULT 'Estudiante',
  `carrera_departamento` varchar(100) NOT NULL,
  `anio_graduacion` varchar(10) DEFAULT NULL,
  `campus_hub` varchar(80) DEFAULT 'North Campus Hub',
  `foto_perfil_url` varchar(255) DEFAULT NULL,
  `verificado` tinyint(1) DEFAULT '0',
  `calificacion_promedio` decimal(3,2) DEFAULT '5.00',
  `total_resenas` int DEFAULT '0',
  `en_linea` tinyint(1) DEFAULT '0',
  `tiempo_respuesta_promedio` varchar(50) DEFAULT 'Menos de 1 hora',
  `fecha_registro` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_usuario`),
  UNIQUE KEY `username` (`username`),
  UNIQUE KEY `correo_institucional` (`correo_institucional`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `usuarios`
--

LOCK TABLES `usuarios` WRITE;
/*!40000 ALTER TABLE `usuarios` DISABLE KEYS */;
INSERT INTO `usuarios` VALUES (1,'Maya Lin','maya_lin','maya.lin@autonoma.edu.co','hash_seguro_123','Estudiante','Ingeniería de Sistemas','2026','North Campus Hub',NULL,1,5.00,4,1,'Menos de 1 hora','2026-11-25 18:11:45'),(2,'Marcus Vance','marcus_v','marcus.vance@autonoma.edu.co','hash_seguro_456','Estudiante','Ingeniería Mecánica','2025','North Campus Hub',NULL,1,4.90,12,1,'Menos de 1 hora','2026-11-25 18:11:45');
/*!40000 ALTER TABLE `usuarios` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `zonas_campus`
--

DROP TABLE IF EXISTS `zonas_campus`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `zonas_campus` (
  `id_zona` int NOT NULL AUTO_INCREMENT,
  `nombre_zona` varchar(100) NOT NULL,
  `es_punto_intercambio_seguro` tinyint(1) DEFAULT '0',
  PRIMARY KEY (`id_zona`),
  UNIQUE KEY `nombre_zona` (`nombre_zona`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `zonas_campus`
--

LOCK TABLES `zonas_campus` WRITE;
/*!40000 ALTER TABLE `zonas_campus` DISABLE KEYS */;
INSERT INTO `zonas_campus` VALUES (1,'North Campus (Commons & Dorms)',0),(2,'Central Quad & Main Library',1),(3,'Engineering Hall & Maker Studio',0),(4,'Off-Campus / Remote Exchange',0);
/*!40000 ALTER TABLE `zonas_campus` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Dumping routines for database 'urequest'
--
SET @@SESSION.SQL_LOG_BIN = @MYSQLDUMP_TEMP_LOG_BIN;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-11-30 16:51:25
