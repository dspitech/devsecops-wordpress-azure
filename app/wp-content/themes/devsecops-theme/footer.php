<?php
/**
 * Pied de page du theme.
 *
 * @package devsecops-theme
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}
?>
<footer class="site-footer">
	<p>
		<?php
		echo esc_html(
			sprintf(
				/* translators: 1: annee, 2: nom du site. */
				__( '%1$s %2$s', 'devsecops-theme' ),
				gmdate( 'Y' ),
				get_bloginfo( 'name' )
			)
		);
		?>
	</p>
</footer>
<?php wp_footer(); ?>
</body>
</html>
