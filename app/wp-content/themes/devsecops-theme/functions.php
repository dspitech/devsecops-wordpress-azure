<?php
/**
 * Fonctions du theme DevSecOps.
 *
 * @package devsecops-theme
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

/**
 * Declare les fonctionnalites du theme.
 *
 * @return void
 */
function devsecops_theme_setup(): void {
	add_theme_support( 'title-tag' );
	add_theme_support( 'post-thumbnails' );
	add_theme_support( 'html5', array( 'search-form', 'comment-form', 'comment-list', 'gallery', 'caption' ) );
	register_nav_menus(
		array(
			'primary' => __( 'Menu principal', 'devsecops-theme' ),
		)
	);
}
add_action( 'after_setup_theme', 'devsecops_theme_setup' );

/**
 * Charge la feuille de style du theme avec un numero de version (invalidation du cache).
 *
 * @return void
 */
function devsecops_theme_assets(): void {
	$theme = wp_get_theme();
	wp_enqueue_style(
		'devsecops-theme',
		get_stylesheet_uri(),
		array(),
		$theme->get( 'Version' )
	);
}
add_action( 'wp_enqueue_scripts', 'devsecops_theme_assets' );

/**
 * Retourne un extrait nettoye et echappe pour l'affichage.
 *
 * @param int $length Nombre de mots maximum.
 * @return string
 */
function devsecops_safe_excerpt( int $length = 40 ): string {
	return esc_html( wp_trim_words( get_the_excerpt(), $length ) );
}
